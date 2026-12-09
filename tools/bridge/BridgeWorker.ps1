# Trusted orchestration; callbacks are host code, never task-supplied.
. (Join-Path $PSScriptRoot 'BridgePublication.ps1')
# Stable report serialization across JSON persistence and process restarts.
function Get-BridgeReportBody($Summary){
 $ordered=[ordered]@{}
 foreach($key in @('schema','issue','taskHash','runId','status','branch','head','pr','attempts','cleanup')){
  if($null -eq $Summary.$key){throw 'REPORT_SUMMARY_FIELD'}
  $ordered[$key]=$Summary.$key
 }
 ConvertTo-Json -InputObject $ordered -Compress
}
function Get-BridgeReportDigest($Summary){
 $sha=[Security.Cryptography.SHA256]::Create()
 try{return [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes((Get-BridgeReportBody $Summary)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function Assert-BridgeReportReceipt($Receipt,$Summary){
 if($Receipt.schema -cne 'dolevi-report-receipt-1' -or $Receipt.runId -cne $Summary.runId -or $Receipt.issue -ne $Summary.issue -or $Receipt.author -cne 'noeht-code' -or ($Receipt.commentId -isnot [int] -and $Receipt.commentId -isnot [long]) -or $Receipt.commentId -le 0 -or $Receipt.bodySha256 -cne (Get-BridgeReportDigest $Summary)){throw 'REPORT_UNCONFIRMED'}
}
function Invoke-BridgeWorkerTask {
 param($Guard,$Identity,[string]$Source,[string]$Destination,[scriptblock]$Refresh,[scriptblock]$Execute,[scriptblock]$Approve,[scriptblock]$Push,[scriptblock]$CreatePR,[scriptblock]$Report,[scriptblock]$Cleanup,[scriptblock]$Provision)
 $ErrorActionPreference='Stop'
 $run=$null;$stage='RUNNER';$branch=$null;$head=$null;$pr=$null
 try{
  $r=Invoke-BridgeTrustedRunner $Guard $Identity $Source $Refresh $Execute $Approve $Provision
  $run=$r.run
  if($r.status -cne 'READY_FOR_PUBLICATION_CHECKS'){throw 'RUNNER_REJECTED'}
  $stage='COMMIT'
  $commit=New-BridgePublicationCommit $Source $Destination $Identity.base
  $head=$commit.head
  $branch='bridge/v060-pilot-'+$Identity.issue+'-'+$run.runId
  Assert-BridgeSameTask $Identity (& $Refresh)
  $stage='PUSH'
  Add-BridgeGuardEvent $Guard $run PUBLICATION_STARTED
  Write-BridgeGuardRecord (Join-Path $Guard.state 'publication-intent.json') @{schema='dolevi-publication-intent-1';runId=$run.runId;branch=$branch;head=$head;base=$Identity.base}
  $receipt=& $Push $Destination $branch $head
  Assert-BridgePublishedRef $receipt $branch $head
  Assert-BridgeSameTask $Identity (& $Refresh)
  $stage='PR'
  Write-BridgeGuardRecord (Join-Path $Guard.state ('pr-intent-'+$run.runId+'.json')) @{runId=$run.runId;branch=$branch;head=$head;base=$Identity.base}
  $receipt=& $CreatePR $branch $head $Identity.base
  Assert-BridgePublishedPR $receipt $branch $head $Identity.base
  $pr=$receipt.number
  Write-BridgeGuardRecord (Join-Path $Guard.state ('publication-receipt-'+$run.runId+'.json')) @{runId=$run.runId;branch=$branch;head=$head;pr=$pr;draft=$true}
  Add-BridgeGuardEvent $Guard $run PUBLICATION_CONFIRMED
  $stage='CLEANUP'
  if((& $Cleanup $Source $Destination) -cne 'CLEANUP_CONFIRMED' -or (Test-Path -LiteralPath $Source) -or (Test-Path -LiteralPath $Destination)){throw 'CLEANUP_UNCONFIRMED'}
  Add-BridgeGuardEvent $Guard $run CLEANUP_CONFIRMED
  $stage='REPORT'
  $summary=@{schema='dolevi-result-2';issue=$Identity.issue;taskHash=$Identity.taskHash;runId=$run.runId;status='PASS';branch=$branch;head=$head;pr=$pr;attempts=$r.attempts;cleanup=$true}
  Write-BridgeGuardRecord (Join-Path $Guard.state ('report-intent-'+$run.runId+'.json')) $summary
  $reportReceipt=& $Report $summary
  Assert-BridgeReportReceipt $reportReceipt $summary
  Write-BridgeGuardRecord (Join-Path $Guard.state ('report-receipt-'+$run.runId+'.json')) $reportReceipt
  Add-BridgeGuardEvent $Guard $run REPORT_CONFIRMED
  $stage='COMPLETE'
  # Preserve intent under a run-specific filename before removing active marker.
  [IO.File]::Move((Join-Path $Guard.state 'publication-intent.json'),(Join-Path $Guard.state ('publication-'+$run.runId+'.json')))
  Complete-BridgeGuardRun $Guard $run PASS $true $true
  return @{status='PASS';branch=$branch;head=$head;pr=$pr;attempts=$r.attempts}
 }catch{
  if($_.Exception.Message -match '\APUBLICATION_GIT_FAILED status=[A-Z_]+ exit=[0-9-]* termination=[A-Z_]+ active=[0-9]* errorType=[A-Za-z0-9.]* hresult=[0-9-]* operation=[A-Za-z0-9-]+\z'){Write-Host $_.Exception.Message}
  $Guard.blocked=$true
  if($run -and -not (Test-Path -LiteralPath (Join-Path $Guard.state 'halt.json'))){
   $reason='OPERATIONAL_FAILURE'
   if($stage -in @('PUSH','PR')){$reason='REMOTE_AMBIGUITY'}
   if($stage -eq 'CLEANUP'){$reason='CLEANUP_UNCONFIRMED'}
   if($stage -eq 'REPORT'){$reason='REPORT_FAILURE'}
   try{Stop-BridgeGuardRun $Guard $reason}catch{}
  }
  return @{status='MANUAL_REVIEW';stage=$stage;branch=$branch;head=$head;pr=$pr}
 }
}
