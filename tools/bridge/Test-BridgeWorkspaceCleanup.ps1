$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
. (Join-Path $PSScriptRoot 'BridgeWorkspaceCleanup.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
$id=[guid]::NewGuid().ToString('N')
$parent=[IO.Path]::GetTempPath()
$state=Join-Path $parent ('bridge-cleanup-test-'+$id)
$a=Join-Path $parent ('agent-'+$id)
$b=Join-Path $parent ('publication-'+$id)
foreach($p in @($state,$a,$b)){[void][IO.Directory]::CreateDirectory($p)}
try{
 $g=@{state=$state}
 Write-BridgeGuardRecord (Join-Path $state 'active-run.json') @{runId=$id}
 Write-BridgeGuardRecord (Join-Path $state ('workspace-'+$id+'.json')) @{runId=$id;source=$a;destination=$b}
 $rejected=$false
 try{Remove-BridgeRecordedWorkspaces $g $a $state|Out-Null}catch{$rejected=$true}
 Check $rejected 'Mismatched cleanup rejected'
 Check ((Test-Path -LiteralPath $a) -and (Test-Path -LiteralPath $b)) 'Rejected cleanup preserves workspaces'
 Check ((Remove-BridgeRecordedWorkspaces $g $a $b) -ceq 'CLEANUP_CONFIRMED') 'Recorded cleanup confirmed'
 Check ((-not (Test-Path -LiteralPath $a)) -and (-not (Test-Path -LiteralPath $b))) 'Both recorded paths absent'
 Write-Host 'WORKSPACE CLEANUP TESTS PASS: 4'
}finally{foreach($p in @($a,$b,$state)){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Recurse -Force}}}
