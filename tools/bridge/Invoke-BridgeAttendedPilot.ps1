param([Parameter(Mandatory=$true)][int]$Issue,[Parameter(Mandatory=$true)][string]$CodexVersion,[Parameter(Mandatory=$true)][string]$ExpectedRevision)
$ErrorActionPreference='Stop'
# Deliberate gate: Package 3 must review and enable this entry point.
throw 'PILOT_DISABLED_PENDING_PACKAGE_3'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
if($Issue -le 0){throw 'INVALID_ISSUE'}
if($env:OPENAI_API_KEY -or $env:CODEX_API_KEY){throw 'API_KEY_NOT_AUTHORIZED'}
$trustedDirectory=$PSScriptRoot
Assert-BridgePilotEnvironment $trustedDirectory $CodexVersion
. (Join-Path $PSScriptRoot 'BridgeWorkspaceCleanup.ps1')
$guardRoot=Join-Path $env:LOCALAPPDATA 'DoleviBridge'
$g=Enter-BridgeGuard $guardRoot
try{
 Set-BridgeExecutableBindings (Read-BridgeExecutableApproval $guardRoot)
 if((Get-BridgeBoundExecutable 'codex.exe') -cne (Get-BridgePilotCodexPath $CodexVersion)){throw 'CODEX_APPROVAL_VERSION'}
 Invoke-BridgeIsolatedGitEnvironment {
 Assert-BridgeIsolatedGitConfig $trustedDirectory
 Assert-BridgeTrustedRevision $trustedDirectory $ExpectedRevision
 Assert-BridgeHostAccount $trustedDirectory
 Assert-BridgePilotHistory $g
 Assert-BridgeGuardDirectory (Join-Path $guardRoot 'claims')
 $identity=Get-BridgeRemoteIdentity $Issue $trustedDirectory
 Write-Host ($identity|ConvertTo-Json -Compress)
 Write-Host 'Attended fixture pilot: may push a unique branch, create a draft PR and post a result. Never merge.'
 if((Read-Host 'Type JA to authorize this exact task for 15 minutes') -cne 'JA'){throw 'APPROVAL_DENIED'}
 Assert-BridgeSameTask $identity (Get-BridgeRemoteIdentity $Issue $trustedDirectory)
 Save-BridgeTaskAuthorization $g $identity JA ([datetime]::UtcNow)
 $parent=[IO.Path]::GetTempPath()
 $id=[guid]::NewGuid().ToString('N')
 $source=Join-Path $parent ('agent-'+$id)
 $destination=Join-Path $parent ('publication-'+$id)
 $refresh={Get-BridgeRemoteIdentity $Issue $trustedDirectory}
 $execute={param($w,$phase) Invoke-BridgeCodexAdapter $w $phase}
 $approve={param($w,$s,$e) Request-BridgeLocalApproval $w $s $e}
 $provision={
  $active=Read-BridgeGuardRecord (Join-Path $g.state 'active-run.json')
  Write-BridgeGuardRecord (Join-Path $g.state ('workspace-'+$active.runId+'.json')) @{runId=$active.runId;source=$source;destination=$destination}
  New-BridgeHostWorkspace $parent ('agent-'+$id) $identity.base|Out-Null
  New-BridgeHostWorkspace $parent ('publication-'+$id) $identity.base|Out-Null
 }
 $push={param($w,$b,$h) Push-BridgeHostCommit $w $b $h $identity.base}
 $create={param($b,$h,$base) New-BridgeHostDraftPR $trustedDirectory $b $h $base}
 $report={param($summary) Send-BridgeHostReport $trustedDirectory $summary}
 $cleanup={param($a,$b) Remove-BridgeRecordedWorkspaces $g $a $b}
 $result=Invoke-BridgeWorkerTask $g $identity $source $destination $refresh $execute $approve $push $create $report $cleanup $provision
 Write-Host ($result|ConvertTo-Json -Compress)
 if($result.status -cne 'PASS'){throw 'PILOT_REQUIRES_MANUAL_REVIEW'}
 }
}finally{Exit-BridgeGuard $g}
