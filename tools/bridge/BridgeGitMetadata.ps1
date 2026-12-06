# Disposable clone policy, not a security boundary against concurrent same-user changes.
function Assert-BridgeGitMetadata([string]$Directory){
 Assert-BridgeGuardDirectory $Directory
 $git=Join-Path $Directory '.git'
 Assert-BridgeGuardDirectory $git
 foreach($relative in @('objects\info\alternates','objects\info\http-alternates','info\attributes','info\grafts','config.worktree','commondir','gitdir','shallow','modules','worktrees','refs\replace','objects\info\commit-graph','objects\info\commit-graphs')){
  if(Test-Path -LiteralPath (Join-Path $git $relative)){throw 'WORKSPACE_METADATA_FORBIDDEN'}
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
   if($entry.PSIsContainer){$stack.Push($entry.FullName)}
  }
 }
 $hooks=Join-Path $git 'hooks'
 if(Test-Path -LiteralPath $hooks){
  Assert-BridgeGuardDirectory $hooks
  if(@(Get-ChildItem -LiteralPath $hooks -Force -ErrorAction Stop).Count -ne 0){throw 'WORKSPACE_METADATA_HOOKS'}
 }
}
