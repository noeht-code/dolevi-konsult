# Trusted cleanup only; no automatic recovery of ambiguous state.
function Assert-BridgeCleanupTree([string]$Path){
 Assert-BridgeGuardDirectory $Path
 $pending=New-Object 'System.Collections.Generic.Stack[string]'
 $pending.Push($Path)
 $count=0
 while($pending.Count -gt 0){
  $dir=$pending.Pop()
  Assert-BridgeGuardDirectory $dir
  foreach($item in Get-ChildItem -LiteralPath $dir -Force -ErrorAction Stop){
   $count++
   if($count -gt 100000){throw 'CLEANUP_TREE_LIMIT'}
   if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'REPARSE_CLEANUP'}
   if($item.PSIsContainer){$pending.Push($item.FullName)}
  }
 }
}
function Remove-BridgeRecordedWorkspaces($Guard,[string]$Source,[string]$Destination){
 $active=Read-BridgeGuardRecord (Join-Path $Guard.state 'active-run.json')
 if($active.runId -cnotmatch '\A[a-f0-9]{32}\z'){throw 'CLEANUP_RUN_ID'}
 $w=Read-BridgeGuardRecord (Join-Path $Guard.state ('workspace-'+$active.runId+'.json'))
 if($w.runId -cne $active.runId -or $w.source -cne $Source -or $w.destination -cne $Destination){throw 'CLEANUP_RECORD_MISMATCH'}
 $parent=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd([char]92)
 $name=[IO.Path]::GetFileName($Source)
 if($name -cnotmatch '\Aagent-[a-f0-9]{32}\z' -or $Source -cne (Join-Path $parent $name) -or $Destination -cne (Join-Path $parent ($name.Replace('agent-','publication-')))){throw 'CLEANUP_PATH'}
 foreach($p in @($Source,$Destination)){Assert-BridgeCleanupTree $p}
 foreach($p in @($Source,$Destination)){
  Assert-BridgeCleanupTree $p
  Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction Stop
  if(Test-Path -LiteralPath $p){throw 'CLEANUP_UNCONFIRMED'}
 }
 return 'CLEANUP_CONFIRMED'
}
