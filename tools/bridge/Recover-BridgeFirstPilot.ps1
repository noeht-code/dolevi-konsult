# Attended recovery of a first pilot stopped before Codex.
# Preserve the entire failed state and all shared claims; never replay.
param([Parameter(Mandatory=$true)][string]$ExpectedRunId)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
$g=Enter-BridgeGuard (Join-Path $env:LOCALAPPDATA 'DoleviBridge')
try{
 $a=Read-BridgeGuardRecord (Join-Path $g.state 'active-run.json')
 $h=Read-BridgeGuardRecord (Join-Path $g.state 'halt.json')
 if($ExpectedRunId -cnotmatch '^[a-f0-9]{32}$' -or $a.runId -cne $ExpectedRunId -or $h.reason -cne 'OPERATIONAL_FAILURE'){throw 'RECOVERY_IDENTITY'}
 $events=@(Get-ChildItem -LiteralPath (Join-Path $g.state 'journal') -Force|Sort-Object Name)
 if($events.Count -ne 2 -or @(Get-ChildItem -LiteralPath (Join-Path $g.state 'results') -Force).Count -ne 0){throw 'RECOVERY_FIRST_RUN_ONLY'}
 for($i=0;$i -lt 2;$i++){
  $e=Read-BridgeGuardRecord $events[$i].FullName
  if($e.runId -cne $a.runId -or $e.seq -ne ($i+1) -or $e.phase -cne @('RUN_CREATED','APPROVAL_CONSUMED')[$i]){throw 'RECOVERY_PHASE'}
 }
 $claim=Read-BridgeGuardRecord (Join-Path $g.root ('claims\noeht-code-dolevi-konsult-'+$a.issue+'.claim'))
 if($claim.runId -cne $a.runId -or $claim.taskHash -cne $a.taskHash){throw 'RECOVERY_CLAIM'}
 $allowed=@('initialized.json','approvals','corrections','results','journal','active-run.json','halt.json',('workspace-'+$a.runId+'.json'))
 foreach($f in Get-ChildItem -LiteralPath $g.state -Force){if($f.Name -cnotin $allowed){throw 'RECOVERY_UNEXPECTED_STATE'}}
 $init=Read-BridgeGuardRecord (Join-Path $g.state 'initialized.json')
 $install=Read-BridgeGuardRecord (Join-Path $g.root 'v060-install.json')
 if($init.schema -cne 'dolevi-guard-2' -or $install.schema -cne 'dolevi-install-1' -or $init.id -cne $install.id){throw 'RECOVERY_INSTALL'}
 $archive=Join-Path $g.root ('v060-failed-'+$a.runId)
 $next=Join-Path $g.root ('v060-recovery-'+$a.runId)
 if((Test-Path -LiteralPath $archive) -or (Test-Path -LiteralPath $next)){throw 'RECOVERY_ALREADY_STAGED'}
 Write-Host ('Archive failed first run '+$a.runId+' issue '+$a.issue+'. Preserve claims and workspaces. No replay.')
 if((Read-Host 'Type JA to recover') -cne 'JA'){throw 'RECOVERY_DENIED'}
 [void][IO.Directory]::CreateDirectory($next)
 foreach($n in @('approvals','corrections','results','journal')){[void][IO.Directory]::CreateDirectory((Join-Path $next $n))}
 Write-BridgeGuardRecord (Join-Path $next 'initialized.json') $init
 [IO.Directory]::Move($g.state,$archive)
 try{[IO.Directory]::Move($next,$g.state)}catch{[IO.Directory]::Move($archive,$g.state);throw}
 Assert-BridgeGuardReady $g
 Write-Host ('FAILED STATE ARCHIVED: '+$archive)
 Write-Host 'RECOVERY PASS'
}finally{Exit-BridgeGuard $g}
