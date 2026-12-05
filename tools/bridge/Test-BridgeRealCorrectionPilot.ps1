# B3.2: one-shot local fixture pilot. No retry or publication.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCorrectionCore.ps1')
$root=$null;$lock=$null;$created=$false;$pilotState=$null
$report=[ordered]@{pilot='B3.2';status='NOT_STARTED';attempts=0;protocol='NOT_RUN';inspection='NOT_RUN';cleanup='NOT_REQUIRED';publication=$false}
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
 $root=Join-Path ([IO.Path]::GetTempPath()) ('dolevi-b32-'+[guid]::NewGuid())
 [void](New-Item -ItemType Directory -Path $root);$created=$true
 git -C $root init --quiet
 if($LASTEXITCODE -ne 0){throw 'Git init failed'}
 git -C $root -c user.name=BridgePilot -c user.email=bridge@example.invalid -c core.hooksPath=NUL commit --quiet --allow-empty -m 'B3.2 empty baseline'
 if($LASTEXITCODE -ne 0){throw 'Git baseline failed'}
 $base=git -C $root rev-parse HEAD
 if($LASTEXITCODE -ne 0 -or $base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid baseline'}
 $changes=@(git -C $root status --porcelain --untracked-files=all --ignored)
 if($LASTEXITCODE -ne 0 -or $changes.Count -ne 0){throw 'Dirty baseline'}
 $remotes=@(git -C $root remote)
 if($LASTEXITCODE -ne 0 -or $remotes.Count -ne 0){throw 'Unexpected remote'}
 Write-Host "B3.2: one initial invocation and at most one separately approved correction; no push, no PR."
 Write-Host "Workspace: $root"
 Write-Host "Executable: $($cmd.Source)"
 Write-Host "Base: $base"
 $pilotState=Join-Path $state ('b32-'+[guid]::NewGuid())
 [void](New-Item -ItemType Directory -Path $pilotState)
 $issue=1 # Synthetic local identity, not a GitHub issue.
 $task='B3.2|'+[guid]::NewGuid().ToString()+'|'+$base+'|'+(Get-BridgeCodexPrompt Initial)+'|'+(Get-BridgeCodexPrompt Correction)+'|INJECT_WRONG'
 $sha=[Security.Cryptography.SHA256]::Create()
 try{$taskHash=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($task)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
 Write-Host "Local pilot task hash: $taskHash"
 Write-Host (Get-BridgeCodexPrompt Initial)
 Write-Host 'After an independently passing initial result, trusted pilot code will inject WRONG into the fixture.'
 Write-Host 'Correction requires a separate JA.'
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
   return $protocol
  }
  $approve={param($workspace,$directory,$evidence)
   $report['evidenceDigest']=$evidence.digest
   Request-BridgeLocalApproval $workspace $directory $evidence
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
  if($result.status -ceq 'READY_FOR_PUBLICATION_CHECKS' -and $result.attempts -eq 2 -and $report.attempts -eq 2 -and $result.consumed -and $report.consumedBeforeCorrection -and $inspection.outcome -ceq 'PASS'){$report.status='PASS'}else{$report.status='MANUAL_REVIEW'}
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
Write-Host 'B3.2 REAL CODEX PILOT PASS'
