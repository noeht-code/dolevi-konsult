# Integration component only: trusted callbacks, no public executable entry point.
# Caller holds both locks, supplies disposable verified workspace and trusted refresh.
. (Join-Path $PSScriptRoot 'BridgeTaskAuthorization.ps1')
. (Join-Path $PSScriptRoot 'BridgeCorrectionCore.ps1')
function Invoke-BridgeTrustedRunner {
 param($Guard,$Identity,[string]$Root,[scriptblock]$Refresh,[scriptblock]$Execute,[scriptblock]$Approve,[scriptblock]$Provision)
 $ErrorActionPreference='Stop'
 $run=$null
 try{
  Assert-BridgeGuardReady $Guard
  Assert-BridgeSameTask $Identity (& $Refresh)
  Assert-BridgeTaskAuthorization $Guard $Identity ([datetime]::UtcNow)
  $run=Start-BridgeGuardRun $Guard $Identity.issue $Identity.taskHash $Identity.base
  Use-BridgeTaskAuthorization $Guard $run $Identity ([datetime]::UtcNow)
  if($Provision){& $Provision | Out-Null}
  Assert-BridgeGuardDirectory $Root
  $state=Join-Path $Guard.state 'corrections'
  $runnerRefresh=$Refresh;$runnerExecute=$Execute;$runnerApprove=$Approve;$runnerIdentity=$Identity
  $refreshBound={
   $observed=& $runnerRefresh
   Assert-BridgeSameTask $runnerIdentity $observed
   return $observed
  }
  $executeBound={
   param($workspace,$phase)
   Assert-BridgeSameTask $runnerIdentity (& $runnerRefresh)
   if($Guard.blocked){throw 'GUARD_BLOCKED'}
   if($phase -ceq 'Initial'){Add-BridgeGuardEvent $Guard $run CODEX_STARTED}
   elseif($phase -ceq 'Correction'){Add-BridgeGuardEvent $Guard $run CORRECTION_STARTED}
   else{throw 'INVALID_PHASE'}
   $protocol=& $runnerExecute $workspace $phase
   if($protocol -cne 'CODEX_PROTOCOL_PASS'){throw 'PROTOCOL_FAILURE'}
   Add-BridgeGuardEvent $Guard $run CODEX_COMPLETED
   if($phase -ceq 'Initial' -and $runnerIdentity.mode -ceq 'v060-fixture-injected'){
    $inspection=Get-BridgeFixtureInspection $workspace $runnerIdentity.base
    if($inspection.outcome -cne 'PASS'){throw 'INJECTION_PRECONDITION'}
    [IO.File]::WriteAllText((Join-Path $workspace 'bridge-pr-smoke.txt'),'WRONG',[Text.Encoding]::ASCII)
   }
   return $protocol
  }
  $approveBound={
   param($workspace,$directory,$evidence)
   Add-BridgeGuardEvent $Guard $run FIXTURE_CONTENT_FAIL
   Add-BridgeGuardEvent $Guard $run AWAIT_CORRECTION_APPROVAL
   & $runnerApprove $workspace $directory $evidence|Out-Null
   Add-BridgeGuardEvent $Guard $run CORRECTION_APPROVED
  }
  $result=Invoke-BridgeCorrectionCore $Root $state $Identity.issue $Identity.taskHash $Identity.base $executeBound $approveBound $refreshBound
  # Core conflates explicit denial with storage errors. Conservatively halt all non-pass outcomes.
  if($result.status -cne 'READY_FOR_PUBLICATION_CHECKS'){throw 'CORE_NOT_READY'}
  Assert-BridgeSameTask $Identity (& $runnerRefresh)
  if((Get-BridgeFixtureInspection $Root $Identity.base).outcome -cne 'PASS'){throw 'FINAL_INSPECTION'}
  Add-BridgeGuardEvent $Guard $run INDEPENDENT_TEST_PASS
  return @{status='READY_FOR_PUBLICATION_CHECKS';run=$run;attempts=$result.attempts;publication=$false}
 }catch{
  Write-Host ('RUNNER_ERROR: '+$_.Exception.Message)
  Write-Host $_.ScriptStackTrace
  $Guard.blocked=$true
  if($run){try{Stop-BridgeGuardRun $Guard OPERATIONAL_FAILURE}catch{}}
  return @{status='MANUAL_REVIEW';run=$run;publication=$false}
 }
 # Active marker intentionally retained even on success. C3/C4 own cleanup/report/publication.
}
