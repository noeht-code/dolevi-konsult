# Exercise actual recovery entry point against isolated synthetic state.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
$old=$env:LOCALAPPDATA
$temp=Join-Path ([IO.Path]::GetTempPath()) ('bridge-recovery-test-'+[guid]::NewGuid().ToString('N'))
try{
 $env:LOCALAPPDATA=$temp
 $root=Join-Path $temp 'DoleviBridge'
 foreach($n in @('approvals','claims')){[void][IO.Directory]::CreateDirectory((Join-Path $root $n))}
 $g=Enter-BridgeGuard $root
 try{
  Initialize-BridgeGuard $g
  $a=Start-BridgeGuardRun $g 16 ('a'*64) ('b'*40)
  Write-BridgeGuardRecord (Join-Path $root 'claims\noeht-code-dolevi-konsult-16.claim') @{runId=$a.runId;taskHash=$a.taskHash;issue=16}
  Add-BridgeGuardEvent $g $a APPROVAL_CONSUMED
  Stop-BridgeGuardRun $g OPERATIONAL_FAILURE
 }finally{Exit-BridgeGuard $g}
 function Read-Host {param($Prompt) 'JA'}
 & (Join-Path $PSScriptRoot 'Recover-BridgeFirstPilot.ps1') -ExpectedRunId $a.runId
 $archive=Join-Path $root ('v060-failed-'+$a.runId)
 foreach($n in @('active-run.json','halt.json','journal','initialized.json')){if(-not (Test-Path -LiteralPath (Join-Path $archive $n))){throw 'ARCHIVE_MISSING'}}
 if(-not (Test-Path -LiteralPath (Join-Path $root 'claims\noeht-code-dolevi-konsult-16.claim'))){throw 'CLAIM_LOST'}
 $g=Enter-BridgeGuard $root
 try{Assert-BridgeGuardReady $g; $new=Start-BridgeGuardRun $g 18 ('c'*64) ('b'*40);if($new.issue -ne 18){throw 'NEW_RUN_FAILED'}}finally{Exit-BridgeGuard $g}
 Write-Host 'RECOVERY COMPONENT TEST PASS'
}finally{
 $env:LOCALAPPDATA=$old
 if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}
}
