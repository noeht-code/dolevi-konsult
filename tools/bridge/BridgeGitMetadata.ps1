# Windows file identity query; fail closed if the link count cannot be read.
function Assert-BridgeSingleLink([string]$Path){
 if(-not ('Dolevi.Bridge.FileLinks' -as [type])){
  Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
namespace Dolevi.Bridge {
 public static class FileLinks {
  [StructLayout(LayoutKind.Sequential)]
  private struct Info {
   public uint Attributes, CreationLow, CreationHigh, AccessLow, AccessHigh,
    WriteLow, WriteHigh, Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
  }
  [DllImport("kernel32.dll", SetLastError=true)]
  private static extern bool GetFileInformationByHandle(SafeFileHandle handle, out Info info);
  public static uint Count(string path) {
   using (var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
    Info info;
    if (!GetFileInformationByHandle(stream.SafeFileHandle, out info))
     throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
    return info.Links;
   }
  }
 }
}
'@
 }
 if([Dolevi.Bridge.FileLinks]::Count($Path) -ne 1){throw 'WORKSPACE_HARDLINK'}
}
# Disposable clone policy, not a security boundary against concurrent same-user changes.
function Assert-BridgeGitMetadata([string]$Directory){
 Assert-BridgeGuardDirectory $Directory
 $git=Join-Path $Directory '.git'
 Assert-BridgeGuardDirectory $git
 foreach($relative in @('objects\info\alternates','objects\info\http-alternates','info\attributes','info\grafts','config.worktree','commondir','gitdir','shallow','modules','worktrees','refs\replace','objects\info\commit-graph','objects\info\commit-graphs')){
  if(Test-Path -LiteralPath (Join-Path $git $relative)){throw 'WORKSPACE_METADATA_FORBIDDEN'}
 }
 $packed=Join-Path $git 'packed-refs'
 if(Test-Path -LiteralPath $packed){
  $item=Get-Item -LiteralPath $packed -Force -ErrorAction Stop
  if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -gt 4194304){throw 'WORKSPACE_PACKED_REFS_TYPE'}
  Assert-BridgeSingleLink $packed
  foreach($line in [IO.File]::ReadAllLines($packed)){
   if($line -match '(?i)\srefs/replace(?:/|$)'){throw 'WORKSPACE_PACKED_REPLACEMENT'}
  }
 }
 $stack=New-Object 'System.Collections.Generic.Stack[string]'
 $stack.Push($git)
 $count=0
 while($stack.Count -gt 0){
  $dir=$stack.Pop()
  Assert-BridgeGuardDirectory $dir
  foreach($entry in (Get-ChildItem -LiteralPath $dir -Force -ErrorAction Stop)){
   $count++
   if($count -gt 100000){throw 'WORKSPACE_METADATA_LIMIT'}
   if($entry.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'WORKSPACE_METADATA_REPARSE'}
   if($entry.Name.EndsWith('.lock',[StringComparison]::OrdinalIgnoreCase)){throw 'WORKSPACE_METADATA_LOCK'}
   if($entry.PSIsContainer){$stack.Push($entry.FullName)}else{Assert-BridgeSingleLink $entry.FullName}
  }
 }
 $hooks=Join-Path $git 'hooks'
 if(Test-Path -LiteralPath $hooks){
  Assert-BridgeGuardDirectory $hooks
  if(@(Get-ChildItem -LiteralPath $hooks -Force -ErrorAction Stop).Count -ne 0){throw 'WORKSPACE_METADATA_HOOKS'}
 }
}
