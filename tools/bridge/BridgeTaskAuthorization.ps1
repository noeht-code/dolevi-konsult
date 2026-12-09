# Trusted caller holds both lifecycle locks. No automatic initialization.
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
. (Join-Path $PSScriptRoot 'BridgeRemoteIdentity.ps1')
function Get-BridgeTaskApprovalPath($Guard,$Identity){
 if($Identity.issue -isnot [int] -or $Identity.issue -le 0){throw 'INVALID_ISSUE'}
 Assert-BridgeGuardDirectory (Join-Path $Guard.state 'approvals')
 Join-Path $Guard.state ("approvals\{0}.json" -f $Identity.issue)
}
function Get-BridgeTaskClaimPath($Guard,$Identity){
 Assert-BridgeGuardDirectory (Join-Path $Guard.root 'claims')
 Join-Path $Guard.root ("claims\noeht-code-dolevi-konsult-{0}.claim" -f $Identity.issue)
}
function Save-BridgeTaskAuthorization($Guard,$Identity,[string]$Decision,[datetime]$Now){
 $ErrorActionPreference='Stop'
 Assert-BridgeGuardReady $Guard
 if($Decision -cne 'JA' -or $Now.Kind -ne [DateTimeKind]::Utc){throw 'APPROVAL_DENIED'}
 $path=Get-BridgeTaskApprovalPath $Guard $Identity
 if(Test-Path -LiteralPath (Get-BridgeTaskClaimPath $Guard $Identity)){throw 'TASK_ALREADY_CLAIMED'}
 $r=@{schema='dolevi-initial-approval-2';issue=$Identity.issue;repository=$Identity.repository;taskId=$Identity.taskId;mode=$Identity.mode;base=$Identity.base;scope=$Identity.scope;taskHash=$Identity.taskHash;decision='JA';expiresUtc=([datetimeoffset]$Now).AddMinutes(15).ToString('o')}
 $temp=Join-Path $Guard.state ('approvals\'+[guid]::NewGuid().ToString('N')+'.tmp')
 try{Write-BridgeGuardRecord $temp $r;[IO.File]::Move($temp,$path)}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -ErrorAction Stop}}
}
function Request-BridgeTaskAuthorization($Guard,[int]$Issue,[string]$TrustedDirectory){
 $ErrorActionPreference='Stop'
 Assert-BridgeGuardReady $Guard
 $i=Get-BridgeRemoteIdentity $Issue $TrustedDirectory
 Write-Host ($i|ConvertTo-Json -Compress)
 Write-Host 'Fixed fixture only. Injected mode deliberately introduces a test failure. No publication in this package.'
 $decision=Read-Host 'Type JA to authorize this exact task for 15 minutes'
 if($decision -cne 'JA'){throw 'APPROVAL_DENIED'}
 Assert-BridgeSameTask $i (Get-BridgeRemoteIdentity $Issue $TrustedDirectory)
 Save-BridgeTaskAuthorization $Guard $i $decision ([datetime]::UtcNow)
}
function Assert-BridgeTaskAuthorization($Guard,$Identity,[datetime]$Now){
 $ErrorActionPreference='Stop'
 $path=Get-BridgeTaskApprovalPath $Guard $Identity
 $a=Read-BridgeGuardRecord $path
 if($a.schema -cne 'dolevi-initial-approval-2' -or $a.decision -cne 'JA' -or $Now.Kind -ne [DateTimeKind]::Utc){throw 'APPROVAL_INVALID'}
 foreach($k in @('issue','repository','taskId','mode','base','scope','taskHash')){
  if($a.$k -cne $Identity[$k]){throw 'APPROVAL_BINDING'}
 }
 $expiry=[datetimeoffset]::ParseExact($a.expiresUtc,'o',[Globalization.CultureInfo]::InvariantCulture)
 if($expiry.Offset -ne [timespan]::Zero -or $expiry.UtcDateTime -le $Now -or $expiry.UtcDateTime -gt $Now.AddMinutes(15)){throw 'APPROVAL_EXPIRED'}
 if(Test-Path -LiteralPath ($path+'.consumed')){throw 'APPROVAL_CONSUMED'}
 if(Test-Path -LiteralPath (Get-BridgeTaskClaimPath $Guard $Identity)){throw 'TASK_ALREADY_CLAIMED'}
}
function Use-BridgeTaskAuthorization($Guard,$Run,$Identity,[datetime]$Now){
 $ErrorActionPreference='Stop'
 try{
  $a=Read-BridgeGuardRecord (Join-Path $Guard.state 'active-run.json')
  if($Guard.blocked -or $a.runId -cne $Run.runId -or $a.issue -ne $Identity.issue -or $a.taskHash -cne $Identity.taskHash -or $a.base -cne $Identity.base){throw 'ACTIVE_BINDING'}
  Assert-BridgeTaskAuthorization $Guard $Identity $Now
  $claim=Get-BridgeTaskClaimPath $Guard $Identity
  Write-BridgeGuardRecord $claim @{schema='dolevi-claim-2';issue=$Identity.issue;taskHash=$Identity.taskHash;runId=$Run.runId}
  $path=Get-BridgeTaskApprovalPath $Guard $Identity
  [IO.File]::Move($path,($path+'.consumed'))
  Add-BridgeGuardEvent $Guard $Run APPROVAL_CONSUMED
 }catch{$Guard.blocked=$true;throw}
}
