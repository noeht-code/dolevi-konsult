# B2 orchestration core. Trusted caller must hold worker lock, establish
# initial authorization, fresh remote identity, workspace and state provenance.
# No standalone entry point, publication or automatic retry.
. (Join-Path $PSScriptRoot 'BridgeLocalApproval.ps1')
. (Join-Path $PSScriptRoot 'BridgeCodexAdapter.ps1')
function Invoke-BridgeCorrectionCore {
 param([string]$Root,[string]$StateDirectory,[int]$Issue,[string]$TaskHash,[string]$Base,
 [scriptblock]$Execute,[scriptblock]$Approve,[scriptblock]$Refresh)
 $ErrorActionPreference='Stop'
 $r=@{status='MANUAL_REVIEW';attempts=0;consumed=$false;history=@()}
 try{
  if($Issue -le 0 -or $TaskHash -cnotmatch '^[a-f0-9]{64}$' -or $Base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid identity'}
  $identity=& $Refresh
  if($identity.taskHash -cne $TaskHash -or $identity.base -cne $Base){$r.status='STOPPED';return $r}
  $head=Invoke-BridgeInspectionGit $Root 'rev-parse HEAD'
  if($head -cne $Base){$r.status='STOPPED';return $r}
  $changes=@(Invoke-BridgeInspectionGit $Root 'status --porcelain --untracked-files=all --ignored')
  if($changes.Count -ne 0 -or (Test-Path -LiteralPath (Join-Path $Root 'bridge-pr-smoke.txt'))){$r.status='STOPPED';return $r}
  $r.attempts=1;$r.history+='INITIAL_RUNNING'
  if((& $Execute $Root 'Initial') -cne 'CODEX_PROTOCOL_PASS'){throw 'Initial protocol failure'}
  $inspection=Get-BridgeFixtureInspection $Root $Base
  $r.history+=$inspection.outcome
  $r.status=Get-BridgeCorrectionDecision 1 $inspection.outcome
  if($r.status -ne 'AWAIT_CORRECTION_APPROVAL'){return $r}
  $r.history+=$r.status
  $e=New-BridgeObservedEvidence $Issue $TaskHash $Base $inspection
  try{
   & $Approve $Root $StateDirectory $e | Out-Null
   $identity=& $Refresh
   $r.consumed=Use-BridgeStoredApproval $Root $StateDirectory $e $identity.taskHash $identity.base
  }catch{Write-Host ('CORRECTION_APPROVAL_ERROR: '+$_.Exception.Message);Write-Host $_.ScriptStackTrace;$r.status='STOPPED';$r.history+='APPROVAL_REJECTED';return $r}
  if(-not $r.consumed){$r.status='STOPPED';return $r}
  $r.attempts=2;$r.history+='CORRECTION_RUNNING'
  if((& $Execute $Root 'Correction') -cne 'CODEX_PROTOCOL_PASS'){throw 'Correction protocol failure'}
  $inspection=Get-BridgeFixtureInspection $Root $Base
  $r.history+=$inspection.outcome
  $r.status=Get-BridgeCorrectionDecision 2 $inspection.outcome
 }catch{Write-Host ('CORRECTION_CORE_ERROR: '+$_.Exception.Message);Write-Host $_.ScriptStackTrace;$r.status='MANUAL_REVIEW';$r.history+='OPERATIONAL_FAILURE'}
 return $r
}
# Production bindings for future trusted runner. Not invoked by component tests.
function Invoke-BridgeCodexCorrectionCore {
 param([string]$Root,[string]$StateDirectory,[int]$Issue,[string]$TaskHash,[string]$Base,[scriptblock]$Refresh)
 Invoke-BridgeCorrectionCore $Root $StateDirectory $Issue $TaskHash $Base {param($r,$p) Invoke-BridgeCodexAdapter $r $p} {param($r,$s,$e) Request-BridgeLocalApproval $r $s $e} $Refresh
}
