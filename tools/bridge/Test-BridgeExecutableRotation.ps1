$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
. (Join-Path $PSScriptRoot 'BridgeExecutableRotation.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-rotate-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
try{
 $ids=@{}
 foreach($n in @('git.exe','gh.exe','codex.exe')){
  $p=Join-Path $root $n
  [IO.File]::WriteAllText($p,'old '+$n)
  $ids[$n]=Get-BridgeExecutableIdentity $n $p
 }
 Save-BridgeExecutableApproval $root $ids JA
 $record=Join-Path $root 'executables.json'
 $oldHash=(Get-FileHash -LiteralPath $record).Hash
 [IO.File]::WriteAllText($ids['codex.exe'].path,'new codex')
 $ids['codex.exe']=Get-BridgeExecutableIdentity 'codex.exe' $ids['codex.exe'].path
 Check (Reject {Update-BridgeExecutableApproval $root $ids NEJ $oldHash}) 'Rotation denial'
 Check ((Get-FileHash -LiteralPath $record).Hash -ceq $oldHash) 'Denial preserves record'
 Check (Reject {Update-BridgeExecutableApproval $root $ids JA ('0'*64)}) 'Wrong previous record hash rejected'
 Update-BridgeExecutableApproval $root $ids JA $oldHash
 $loaded=Read-BridgeExecutableApproval $root
 Check ($loaded['codex.exe'].sha256 -ceq $ids['codex.exe'].sha256) 'New approval verified'
 $archives=@(Get-ChildItem -LiteralPath $root -Filter 'executables-previous-*.json')
 Check ($archives.Count -eq 1) 'Exactly one archive'
 Check ((Get-FileHash -LiteralPath $archives[0].FullName).Hash -ceq $oldHash) 'Previous bytes preserved'
 Check (Reject {Update-BridgeExecutableApproval $root $ids JA $oldHash}) 'Stale rotation rejected'
 [IO.File]::WriteAllText((Join-Path $root 'executables-next-interrupted.json'),'synthetic')
 Check (Reject {Read-BridgeExecutableApproval $root}) 'Interrupted rotation blocks durable approval'
 Remove-Item -LiteralPath (Join-Path $root 'executables-next-interrupted.json') -Force
 [IO.File]::WriteAllText((Join-Path $root 'executables-rotation-intent.json'),'synthetic')
 Check (Reject {Read-BridgeExecutableApproval $root}) 'Unreconciled rotation intent blocks approval'
 Write-Host 'EXECUTABLE ROTATION TESTS PASS: 9'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
