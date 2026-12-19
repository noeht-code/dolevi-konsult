# B3.3 attended negative pilot, one scenario per invocation.
param([Parameter(Mandatory=$true)][ValidateSet('Deny','ChangedEvidence','RepeatFailure','ProcessFailure','Replay')][string]$Scenario)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCorrectionCore.ps1')
$root=$null;$lock=$null;$created=$false;$pilotState=$null
$report=[ordered]@{pilot='B3.3';scenario=$Scenario;status='NOT_STARTED';attempts=0;codexCalls=0;protocol='NOT_RUN';inspection='NOT_RUN';cleanup='NOT_REQUIRED';publication=$false}
try{
 $cmd=Get-Command codex.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1
 $expected=Join-Path $env:LOCALAPPDATA 'Programs\OpenAI\Codex\bin\codex.exe'
 if($cmd.Source -ine $expected){throw 'Unexpected Codex executable'}
 if($env:OPENAI_API_KEY -or $env:CODEX_API_KEY){throw 'API key environment present; pilot requires existing ChatGPT login'}
 $state=Join-Path $env:LOCALAPPDATA 'DoleviBridge'
 if(-not (Test-Path -LiteralPath $state)){[void](New-Item -ItemType Directory -Path $state)}
 $dir=Get-Item -LiteralPath $state -Force
 if(-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid state directory'}
 $lock=[IO.File]::Open((Join-Path $state 'worker.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $root=Join-Path ([IO.Path]::GetTempPath()) ('dolevi-b33-'+[guid]::NewGuid())
 [void](New-Item -ItemType Directory -Path $root);$created=$true
 git -C $root init --quiet
 if($LASTEXITCODE -ne 0){throw 'Git init failed'}
 git -C $root -c user.name=BridgePilot -c user.email=bridge@example.invalid -c core.hooksPath=NUL commit --quiet --allow-empty -m 'B3.3 empty baseline'
 if($LASTEXITCODE -ne 0){throw 'Git baseline failed'}
 $base=git -C $root rev-parse HEAD
 if($LASTEXITCODE -ne 0 -or $base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid baseline'}
 $changes=@(git -C $root status --porcelain --untracked-files=all --ignored)
 if($LASTEXITCODE -ne 0 -or $changes.Count -ne 0){throw 'Dirty baseline'}
 $remotes=@(git -C $root remote)
 if($LASTEXITCODE -ne 0 -or $remotes.Count -ne 0){throw 'Unexpected remote'}
 Write-Host "B3.3: one initial invocation and at most one separately approved correction; no push, no PR."
 Write-Host "Workspace: $root"
 Write-Host "Executable: $($cmd.Source)"
 Write-Host "Base: $base"
 $pilotState=Join-Path $state ('b33-'+[guid]::NewGuid())
 [void](New-Item -ItemType Directory -Path $pilotState)
 $issue=1 # Synthetic local identity, not a GitHub issue.
 $task='B3.3|'+[guid]::NewGuid().ToString()+'|'+$base+'|'+(Get-BridgeCodexPrompt Initial)+'|'+(Get-BridgeCodexPrompt Correction)+'|INJECT_WRONG|'+$Scenario
 $sha=[Security.Cryptography.SHA256]::Create()
 try{$taskHash=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($task)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
 Write-Host "Local pilot task hash: $taskHash"
 Write-Host (Get-BridgeCodexPrompt Initial)
 if($Scenario -eq 'ProcessFailure'){Write-Host 'This scenario uses a supervised PowerShell exit 7 fixture instead of Codex.'}
 else{Write-Host 'After an independently passing initial result, trusted pilot code will inject WRONG into the fixture.'}
 Write-Host "Scenario: $Scenario. Correction requires a separate JA."
 Write-Host 'Deny: enter NEJ at correction prompt. Other scenarios: enter JA if prompted.'
 Write-Host 'Use existing ChatGPT login only; no paid API authorization.'
 if((Read-Host 'Type JA to authorize initial invocation and controlled fault injection') -cne 'JA'){$report.status='DENIED'}
 else{
  $execute={
   param($workspace,$phase)
   if($phase -eq 'Correction'){
    $marker=Join-Path $pilotState 'correction-1.consumed'
    if(-not (Test-Path -LiteralPath $marker -PathType Leaf)){throw 'Missing consumed marker'}
    $report['consumedBeforeCorrection']=$true
   }
   $report.attempts++
   if($Scenario -eq 'ProcessFailure'){
    $native=Join-Path $PSHOME 'powershell.exe'
    $failure=Invoke-BridgeSupervisedProcess $native '-NoProfile -NonInteractive -Command "exit 7"' $workspace
    $report['processStatus']=$failure.status
    $report['processExit']=$failure.exitCode
    $report['processRejected']= -not (Test-BridgeCodexProcessResult $failure)
    if($failure.status -cne 'NONZERO_EXIT' -or $failure.exitCode -ne 7 -or -not $report.processRejected){throw 'Unexpected process fixture'}
    throw 'Controlled process failure'
   }
   $report['codexCalls']=[int]$report['codexCalls']+1
   $protocol=Invoke-BridgeCodexAdapter $workspace $phase
   $report.protocol=$protocol
   if($phase -eq 'Initial'){
    $initial=Get-BridgeFixtureInspection $workspace $base
    $report['initialInspection']=$initial.outcome
    if($initial.outcome -cne 'PASS'){throw 'Initial result not passing; no injection'}
    [IO.File]::WriteAllBytes((Join-Path $workspace 'bridge-pr-smoke.txt'),[Text.Encoding]::ASCII.GetBytes('WRONG'))
    $injected=Get-BridgeFixtureInspection $workspace $base
    if($injected.outcome -cne 'FIXTURE_CONTENT_FAIL'){throw 'Injection not verified'}
    $report['injectedInspection']=$injected.outcome
    $report['injectedHash']=$injected.observedHash
   }
   if($phase -eq 'Correction'){
    $corrected=Get-BridgeFixtureInspection $workspace $base
    $report['correctionBeforeInjection']=$corrected.outcome
    if($corrected.outcome -cne 'PASS'){throw 'Correction did not pass before injection'}
    if($Scenario -in @('RepeatFailure','Replay')){
     [IO.File]::WriteAllBytes((Join-Path $workspace 'bridge-pr-smoke.txt'),[Text.Encoding]::ASCII.GetBytes('WRONG'))
    }
   }
   return $protocol
  }
  $approve={param($workspace,$directory,$evidence)
   $report['evidenceDigest']=$evidence.digest
   $report['evidence']=$evidence
   try{$approvalPath=Request-BridgeLocalApproval $workspace $directory $evidence}
   catch{if($_.Exception.Message -ceq 'Correction not approved'){$report['explicitDenial']=$true};throw}
   $report['approvalSaved']=$true
   if($Scenario -eq 'ChangedEvidence'){
    [IO.File]::WriteAllBytes((Join-Path $workspace 'bridge-pr-smoke.txt'),[Text.Encoding]::ASCII.GetBytes('OTHER'))
    $changed=Get-BridgeFixtureInspection $workspace $base
    $report['changedHash']=$changed.observedHash
    if($changed.outcome -cne 'FIXTURE_CONTENT_FAIL' -or $changed.observedHash -ceq $evidence.observedHash){throw 'Evidence injection failed'}
   }
   return $approvalPath
  }
  $refresh={
   $current=git -C $root rev-parse HEAD
   if($LASTEXITCODE -ne 0){throw 'Identity refresh failed'}
   @{taskHash=$taskHash;base=$current}
  }
  $result=Invoke-BridgeCorrectionCore $root $pilotState $issue $taskHash $base $execute $approve $refresh
  $report['coreStatus']=$result.status
  $report['history']=$result.history
  $report['consumed']=$result.consumed
  $inspection=Get-BridgeFixtureInspection $root $base
  $report.inspection=$inspection.outcome
  $report['observedHash']=$inspection.observedHash
  $report['observedLength']=$inspection.observedLength
  $marker=Join-Path $pilotState 'correction-1.consumed'
  $report['markerExists']=Test-Path -LiteralPath $marker -PathType Leaf
  $pass=$false
  switch($Scenario){
   'Deny' {$pass=$report.explicitDenial -and $result.status -ceq 'STOPPED' -and $report.attempts -eq 1 -and $report.codexCalls -eq 1 -and $report.injectedInspection -ceq 'FIXTURE_CONTENT_FAIL' -and $result.history[-1] -ceq 'APPROVAL_REJECTED' -and -not $report.markerExists -and -not (Test-Path -LiteralPath (Join-Path $pilotState 'correction-1.approval.json'))}
   'ChangedEvidence' {$pass=$result.status -ceq 'STOPPED' -and $report.attempts -eq 1 -and $report.codexCalls -eq 1 -and $report.approvalSaved -and $report.changedHash -and $report.changedHash -ceq $inspection.observedHash -and $result.history[-1] -ceq 'APPROVAL_REJECTED' -and -not $report.markerExists}
   'RepeatFailure' {$pass=$result.status -ceq 'STOPPED' -and $report.attempts -eq 2 -and $report.codexCalls -eq 2 -and $result.consumed -and $report.consumedBeforeCorrection -and $report.markerExists -and $report.correctionBeforeInjection -ceq 'PASS' -and $inspection.outcome -ceq 'FIXTURE_CONTENT_FAIL'}
   'ProcessFailure' {$pass=$result.status -ceq 'MANUAL_REVIEW' -and $report.attempts -eq 1 -and -not $report.codexCalls -and $report.processStatus -ceq 'NONZERO_EXIT' -and $report.processExit -eq 7 -and $report.processRejected -and $result.history[-1] -ceq 'OPERATIONAL_FAILURE' -and -not $report.markerExists}
   'Replay' {
    if($result.status -ceq 'STOPPED' -and $report.attempts -eq 2 -and $report.codexCalls -eq 2 -and $result.consumed -and $report.consumedBeforeCorrection -and $report.markerExists -and $report.correctionBeforeInjection -ceq 'PASS' -and $inspection.observedHash -ceq $report.evidence.observedHash){
     $before=[IO.File]::ReadAllText($marker)
     try{Use-BridgeStoredApproval $root $pilotState $report.evidence $taskHash $base | Out-Null;$report['replayRejected']=$false}
     catch {
      $ex=$_.Exception
      while($ex.InnerException){$ex=$ex.InnerException}
      $report['replayRejected']=($ex -is [IO.IOException] -and (($ex.HResult -band 65535) -in @(80,183)))
     }
     $pass=$report.replayRejected -and $before -ceq $report.evidence.digest -and [IO.File]::ReadAllText($marker) -ceq $before
    }
   }
  }
  if($pass -and -not $script:BridgePipeCleanupBlocked){$report.status='PASS'}else{$report.status='MANUAL_REVIEW'}
 }
}catch{$report.status='MANUAL_REVIEW';Write-Host ('Pilot stopped: '+$_.Exception.GetType().Name)}
finally{
 if($created){
  if($script:BridgePipeCleanupBlocked){$report.cleanup='RETAINED_MANUAL_REVIEW';$report.status='MANUAL_REVIEW'}
  else{
   try{
    $item=Get-Item -LiteralPath $root -Force
    if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Workspace reparse point'}
    # Do not recursively remove unexpected trees after an unverified execution.
    if($report.attempts -gt 0 -and $report.status -ne 'PASS'){$report.cleanup='RETAINED_MANUAL_REVIEW'}
    else{Remove-Item -LiteralPath $root -Recurse -Force;$report.cleanup='REMOVED'}
   }catch{$report.cleanup='RETAINED_MANUAL_REVIEW';$report.status='MANUAL_REVIEW'}
  }
  if($report.cleanup -eq 'RETAINED_MANUAL_REVIEW'){Write-Host "Retained workspace: $root"}
 }
 if($pilotState){Write-Host "Retained local approval evidence: $pilotState"}
 if($lock){$lock.Dispose()}
}
$report|ConvertTo-Json -Compress
if($report.status -ne 'PASS' -or $report.cleanup -ne 'REMOVED'){exit 1}
Write-Host "B3.3 NEGATIVE PILOT PASS: $Scenario"
