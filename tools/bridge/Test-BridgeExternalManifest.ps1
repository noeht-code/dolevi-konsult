param(
 [Parameter(Mandatory=$true)][string]$RepositoryRoot,
 [Parameter(Mandatory=$true)][string]$ManifestPath,
 [Parameter(Mandatory=$true)][string]$ExpectedManifestSha256
)
$ErrorActionPreference='Stop'
# Install and authenticate this verifier independently before use.
# Read-only candidate; never launches Bridge or changes pilot gates.
function Assert-PlainPath([string]$Path){
 $item=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MANIFEST_REPARSE'}
 if($item.PSIsContainer){$parent=$item.Parent}else{$parent=$item.Directory}
 while($null -ne $parent){
  if($parent.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'MANIFEST_REPARSE'}
  $parent=$parent.Parent
 }
 return $item
}
if($ExpectedManifestSha256 -cnotmatch '\A[a-fA-F0-9]{64}\z'){throw 'MANIFEST_HASH_REQUIRED'}
$root=Assert-PlainPath ([IO.Path]::GetFullPath($RepositoryRoot))
if(-not $root.PSIsContainer){throw 'MANIFEST_ROOT'}
$manifest=Assert-PlainPath ([IO.Path]::GetFullPath($ManifestPath))
if($manifest.PSIsContainer -or $manifest.Length -gt 262144){throw 'MANIFEST_TYPE'}
if($manifest.FullName.StartsWith(($root.FullName.TrimEnd([char]92)+[char]92),[StringComparison]::OrdinalIgnoreCase)){throw 'MANIFEST_INSIDE_REPOSITORY'}
$bytes=[IO.File]::ReadAllBytes($manifest.FullName)
$sha=[Security.Cryptography.SHA256]::Create()
try{$actual=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}finally{$sha.Dispose()}
if($actual -ine $ExpectedManifestSha256){throw 'MANIFEST_HASH_MISMATCH'}
$expected=@{}
foreach($line in ([Text.Encoding]::UTF8.GetString($bytes) -split '\r?\n')){
 if($line -ceq ''){continue}
 if($line -cnotmatch '\A([a-fA-F0-9]{64})  (tools/bridge/[A-Za-z0-9._/-]+)\z'){throw 'MANIFEST_ENTRY'}
 $hash=$Matches[1];$relative=$Matches[2]
 if(@($relative.Split('/')|Where-Object {$_ -cin @('','.','..')}).Count -ne 0 -or $expected.ContainsKey($relative)){throw 'MANIFEST_PATH'}
 $expected[$relative]=$hash
 if($expected.Count -gt 1000){throw 'MANIFEST_LIMIT'}
}
if($expected.Count -eq 0){throw 'MANIFEST_EMPTY'}
$bridge=Assert-PlainPath (Join-Path $root.FullName 'tools\bridge')
if(-not $bridge.PSIsContainer){throw 'MANIFEST_BRIDGE_ROOT'}
$pending=New-Object 'System.Collections.Generic.Stack[string]'
$pending.Push($bridge.FullName)
$count=0
while($pending.Count -gt 0){
 $dir=$pending.Pop()
 foreach($entry in Get-ChildItem -LiteralPath $dir -Force -ErrorAction Stop){
  $count++
  if($count -gt 2000){throw 'MANIFEST_TREE_LIMIT'}
  $item=Assert-PlainPath $entry.FullName
  if($item.PSIsContainer){$pending.Push($item.FullName);continue}
  $relative=$item.FullName.Substring($root.FullName.TrimEnd([char]92).Length+1).Replace('\','/')
  if(-not $expected.ContainsKey($relative)){throw 'MANIFEST_EXTRA_FILE'}
  if((Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -ine $expected[$relative]){throw 'MANIFEST_SOURCE_MISMATCH'}
  $expected.Remove($relative)
 }
}
if($expected.Count -ne 0){throw 'MANIFEST_MISSING_FILE'}
Write-Host 'EXTERNAL MANIFEST VERIFICATION PASS (READ ONLY)'
