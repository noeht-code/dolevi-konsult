# B3.1: one-shot local fixture pilot. No retry or publication.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCodexAdapter.ps1')
. (Join-Path $PSScriptRoot 'BridgeFixtureInspection.ps1')
$root=$null;$lock=$null;$created=$false
$report=[ordered]@{pilot='B3.1';status='NOT_STARTED';attempts=0;protocol='NOT_RUN';inspection='NOT_RUN';cleanup='NOT_REQUIRED';publication=$false}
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
 $root=Join-Path ([IO.Path]::GetTempPath()) ('dolevi-b31-'+[guid]::NewGuid())
 [void](New-Item -ItemType Directory -Path $root);$created=$true
 git -C $root init --quiet
 if($LASTEXITCODE -ne 0){throw 'Git init failed'}
 git -C $root -c user.name=BridgePilot -c user.email=bridge@example.invalid -c core.hooksPath=NUL commit --quiet --allow-empty -m 'B3.1 empty baseline'
 if($LASTEXITCODE -ne 0){throw 'Git baseline failed'}
 $base=git -C $root rev-parse HEAD
 if($LASTEXITCODE -ne 0 -or $base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid baseline'}
 $changes=@(git -C $root status --porcelain --untracked-files=all --ignored)
 if($LASTEXITCODE -ne 0 -or $changes.Count -ne 0){throw 'Dirty baseline'}
 $remotes=@(git -C $root remote)
 if($LASTEXITCODE -ne 0 -or $remotes.Count -ne 0){throw 'Unexpected remote'}
 Write-Host "B3.1: one real Codex invocation; no retry, no push, no PR."
 Write-Host "Workspace: $root"
 Write-Host "Executable: $($cmd.Source)"
 Write-Host "Base: $base"
 Write-Host (Get-BridgeCodexPrompt Initial)
 Write-Host 'Use existing ChatGPT login only; no paid API authorization.'
 if((Read-Host 'Type JA to authorize this single invocation') -cne 'JA'){$report.status='DENIED'}
 else{
  $report.attempts=1
  $report.protocol=Invoke-BridgeCodexAdapter $root Initial
  $inspection=Get-BridgeFixtureInspection $root $base
  $report.inspection=$inspection.outcome
  $report['observedHash']=$inspection.observedHash
  $report['observedLength']=$inspection.observedLength
  if($report.protocol -ceq 'CODEX_PROTOCOL_PASS' -and $inspection.outcome -ceq 'PASS'){$report.status='PASS'}else{$report.status='MANUAL_REVIEW'}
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
    if($report.attempts -eq 1 -and $report.status -ne 'PASS'){$report.cleanup='RETAINED_MANUAL_REVIEW'}
    else{Remove-Item -LiteralPath $root -Recurse -Force;$report.cleanup='REMOVED'}
   }catch{$report.cleanup='RETAINED_MANUAL_REVIEW';$report.status='MANUAL_REVIEW'}
  }
  if($report.cleanup -eq 'RETAINED_MANUAL_REVIEW'){Write-Host "Retained workspace: $root"}
 }
 if($lock){$lock.Dispose()}
}
$report|ConvertTo-Json -Compress
if($report.status -ne 'PASS' -or $report.cleanup -ne 'REMOVED'){exit 1}
Write-Host 'B3.1 REAL CODEX PILOT PASS'
