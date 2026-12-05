# Simulation-only orchestration. No Codex, network, push, commit or PR.
. (Join-Path $PSScriptRoot 'BridgeLocalApproval.ps1')
function Invoke-BridgeSimulatedLoop {
 param([ValidateSet('Pass','Correct','Deny','RepeatFailure','ScopeFailure','ChangedEvidence','OperationalFailure','CorrectionScopeFailure','CorrectionOperationalFailure','ExpiredApproval','ChangedTask')][string]$Scenario)
 $ErrorActionPreference='Stop'
 $temp=Join-Path ([IO.Path]::GetTempPath()) ('bridge-sim-'+[guid]::NewGuid().ToString())
 $root=Join-Path $temp 'repo';$state=Join-Path $temp 'state'
 $r=@{status='MANUAL_REVIEW';attempts=0;consumed=$false;cleanup=$false;history=@();publication=$false}
 $lock=$null
 try{
  [IO.Directory]::CreateDirectory($root)|Out-Null
  [IO.Directory]::CreateDirectory($state)|Out-Null
  $lock=[IO.File]::Open((Join-Path $state 'worker.lock'),[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  & git -C $root init -q
  if($LASTEXITCODE -ne 0){throw 'Git init failed'}
  & git -C $root -c user.name=BridgeSimulation -c user.email=bridge@example.invalid commit --allow-empty -qm baseline
  if($LASTEXITCODE -ne 0){throw 'Git baseline failed'}
  $base=& git -C $root rev-parse HEAD
  if($LASTEXITCODE -ne 0){throw 'Git HEAD failed'}
  $hash='a'*64;$file=Join-Path $root 'bridge-pr-smoke.txt'
  $r.attempts=1;$r.history+= 'INITIAL_RUNNING'
  if($Scenario -eq 'OperationalFailure'){throw 'Simulated initial execution failure'}
  $content='WRONG'
  if($Scenario -eq 'Pass'){$content='DOLEVI BRIDGE PR TEST'}
  [IO.File]::WriteAllText($file,$content,[Text.Encoding]::ASCII)
  if($Scenario -eq 'ScopeFailure'){[IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'extra')}
  $inspection=Get-BridgeFixtureInspection $root $base
  $r.history+=$inspection.outcome
  $r.status=Get-BridgeCorrectionDecision 1 $inspection.outcome
  if($r.status -eq 'AWAIT_CORRECTION_APPROVAL'){
   $r.history+=$r.status
   $e=New-BridgeObservedEvidence 99 $hash $base $inspection
   if($Scenario -eq 'Deny'){$r.status='STOPPED';$r.history+='APPROVAL_DENIED'}
   else{
    $now=[datetimeoffset]::UtcNow
    if($Scenario -eq 'ExpiredApproval'){$now=$now.AddMinutes(-16)}
    Save-BridgeLocalApproval $state $e 'JA' $now|Out-Null
    if($Scenario -eq 'ChangedEvidence'){[IO.File]::WriteAllText($file,'OTHER',[Text.Encoding]::ASCII)}
    $currentHash=$hash
    if($Scenario -eq 'ChangedTask'){$currentHash='b'*64}
    try{
     $r.consumed=Use-BridgeStoredApproval $root $state $e $currentHash $base
    }catch{$r.status='STOPPED';$r.history+='APPROVAL_REJECTED'}
    if($r.consumed){
     $r.attempts=2;$r.history+='CORRECTION_RUNNING'
     if($Scenario -eq 'CorrectionOperationalFailure'){throw 'Simulated correction execution failure'}
     if($Scenario -ne 'RepeatFailure'){[IO.File]::WriteAllText($file,'DOLEVI BRIDGE PR TEST',[Text.Encoding]::ASCII)}
     if($Scenario -eq 'CorrectionScopeFailure'){[IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'extra')}
     $inspection=Get-BridgeFixtureInspection $root $base
     $r.history+=$inspection.outcome
     $r.status=Get-BridgeCorrectionDecision 2 $inspection.outcome
    }
   }
  }
 }catch{$r.status='MANUAL_REVIEW';$r.history+='OPERATIONAL_FAILURE'}
 finally{
  if($null -ne $lock){$lock.Dispose()}
  try{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Stop};$r.cleanup= -not (Test-Path -LiteralPath $temp)}catch{$r.cleanup=$false}
  if(-not $r.cleanup){$r.status='MANUAL_REVIEW'}
 }
 return $r
}
