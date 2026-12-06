$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-exe-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
try{
 $p=Join-Path $root 'codex.exe'
 [IO.File]::WriteAllText($p,'synthetic')
 $i=Get-BridgeExecutableIdentity 'codex.exe' $p
 Check ($i.sha256 -ceq (Get-FileHash -LiteralPath $p).Hash) 'Hash inventory'
 $j=Get-BridgeExecutableIdentity 'codex.exe' $p $i.sha256
 Check ($j.path -ceq $i.path) 'Exact identity accepted'
 [IO.File]::WriteAllText($p,'changed')
 Check (Reject {Get-BridgeExecutableIdentity 'codex.exe' $p $i.sha256}) 'Changed bytes rejected'
 Check (Reject {Get-BridgeExecutableIdentity 'git.exe' $p}) 'Wrong executable name rejected'
 Check (Reject {Get-BridgeExecutableIdentity 'codex.exe' 'codex.exe'}) 'Relative path rejected'
 Check (Reject {Get-BridgePilotCodexPath '..\current'}) 'Invalid version rejected'
 Check ((Get-BridgePilotCodexPath '0.172.0').EndsWith('releases\0.172.0-x86_64-pc-windows-msvc\bin\codex.exe')) 'Explicit release path'
 $ids=@{}
 foreach($n in @('git.exe','gh.exe','codex.exe')){
  $file=Join-Path $root $n
  [IO.File]::WriteAllText($file,'synthetic '+$n)
  $ids[$n]=Get-BridgeExecutableIdentity $n $file
 }
 Set-BridgeExecutableBindings $ids
 Check ((Get-BridgeBoundExecutable 'codex.exe') -ceq $ids['codex.exe'].path) 'Bound path selected instead of PATH'
 Check (Reject {Get-BridgeBoundExecutable 'unknown.exe'}) 'Unbound name rejected'
 [IO.File]::WriteAllText($ids['codex.exe'].path,'changed again')
 Check (Reject {Get-BridgeBoundExecutable 'codex.exe'}) 'Changed bound bytes rejected'
 Write-Host 'EXECUTABLE IDENTITY TESTS PASS: 10'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
