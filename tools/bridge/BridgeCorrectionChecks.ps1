# Pure decision component; does not execute or authorize Codex.
function Get-BridgeCorrectionDecision {
 param([int]$Attempt,[string]$Outcome)
 if($Attempt -notin @(1,2)){return 'STOPPED'}
 switch -CaseSensitive ($Outcome){
  'PASS' {return 'READY_FOR_PUBLICATION_CHECKS'}
  'FIXTURE_CONTENT_FAIL' {if($Attempt -eq 1){return 'AWAIT_CORRECTION_APPROVAL'};return 'STOPPED'}
  'SECURITY_FAIL' {return 'STOPPED'}
  'SCOPE_FAIL' {return 'STOPPED'}
  'BASE_FAIL' {return 'STOPPED'}
  'APPROVAL_FAIL' {return 'STOPPED'}
  default {return 'MANUAL_REVIEW'}
 }
}
function Test-BridgeCorrectionBinding {
 param($Evidence,$Approval,[string]$CurrentTaskHash,[string]$CurrentBase,[datetimeoffset]$Now)
 # Binding check only: caller must establish local provenance and atomically consume approval.
 try {
  if($null -eq $Evidence -or $null -eq $Approval){return $false}
  if($Evidence.schema -cne 'dolevi-correction-evidence-1' -or $Approval.schema -cne 'dolevi-correction-approval-1'){return $false}
  if($Evidence.attempt -ne 1 -or $Approval.attempt -ne 2 -or $Evidence.outcome -cne 'FIXTURE_CONTENT_FAIL'){return $false}
  if($Evidence.issue -isnot [int] -and $Evidence.issue -isnot [long]){return $false}
  if($Evidence.issue -le 0 -or $Approval.issue -ne $Evidence.issue){return $false}
  if($Evidence.scope -cne 'bridge-pr-smoke.txt' -or $Approval.scope -cne $Evidence.scope){return $false}
  if($Evidence.taskHash -cnotmatch '^[a-f0-9]{64}$' -or $Evidence.base -cnotmatch '^[a-f0-9]{40}$' -or $Evidence.digest -cnotmatch '^[a-f0-9]{64}$'){return $false}
  if($Approval.taskHash -cne $Evidence.taskHash -or $CurrentTaskHash -cne $Evidence.taskHash){return $false}
  if($Approval.base -cne $Evidence.base -or $CurrentBase -cne $Evidence.base -or $Approval.evidenceDigest -cne $Evidence.digest){return $false}
  if($Approval.decision -cne 'JA' -or $Approval.consumed -isnot [bool] -or $Approval.consumed){return $false}
  $expiry=[datetimeoffset]::ParseExact($Approval.expiresUtc,'o',[Globalization.CultureInfo]::InvariantCulture)
  if($expiry.Offset -ne [timespan]::Zero -or $expiry -le $Now){return $false}
  return $true
 }catch{return $false}
}
