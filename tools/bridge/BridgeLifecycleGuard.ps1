# Trusted caller only. Hold both locks for entire lifecycle. No recovery or queue execution.
function Assert-BridgeGuardDirectory([string]$Path){
 $item=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if(-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid guard directory'}
 if($item.Parent){Assert-BridgeGuardDirectory $item.Parent.FullName}
}
function Write-BridgeGuardRecord([string]$Path,$Record){
 $bytes=[Text.Encoding]::UTF8.GetBytes(($Record|ConvertTo-Json -Depth 5 -Compress))
 if($bytes.Length -gt 8192){throw 'Guard record too large'}
 $s=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$s.Write($bytes,0,$bytes.Length);$s.Flush($true)}finally{$s.Dispose()}
}
function Enter-BridgeGuard([string]$Root){
 Assert-BridgeGuardDirectory $Root
 Assert-BridgeGuardDirectory (Join-Path $Root 'approvals')
 $locks=@()
 try{
  foreach($p in @('approvals\worker.lock','worker.lock')){
   $path=Join-Path $Root $p
   if(Test-Path -LiteralPath $path){$f=Get-Item -LiteralPath $path -Force;if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid lock path'}}
   $locks+= [IO.File]::Open($path,[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
  }
  @{root=$Root;state=(Join-Path $Root 'v060');locks=$locks}
 }catch{foreach($l in $locks){$l.Dispose()};throw}
}
function Exit-BridgeGuard($Guard){
 for($i=$Guard.locks.Count-1;$i -ge 0;$i--){$Guard.locks[$i].Dispose()}
}
function Initialize-BridgeGuard($Guard){
 # Explicit attended caller authorization required. Never call on normal startup.
 if(Test-Path -LiteralPath $Guard.state){throw 'State already exists; no reinitialization'}
 [void][IO.Directory]::CreateDirectory($Guard.state)
 foreach($n in @('approvals','corrections','results','journal')){[void][IO.Directory]::CreateDirectory((Join-Path $Guard.state $n))}
 Write-BridgeGuardRecord (Join-Path $Guard.state 'initialized.json') @{schema='dolevi-guard-1'}
}
function Assert-BridgeGuardReady($Guard){
 Assert-BridgeGuardDirectory $Guard.state
 foreach($n in @('approvals','corrections','results','journal')){Assert-BridgeGuardDirectory (Join-Path $Guard.state $n)}
 foreach($n in @('active-run.json','halt.json')){if(Test-Path -LiteralPath (Join-Path $Guard.state $n)){throw 'Guard blocked; manual review required'}}
 $p=Join-Path $Guard.state 'initialized.json'
 $f=Get-Item -LiteralPath $p -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 8192){throw 'Invalid initialization record'}
 $r=[IO.File]::ReadAllText($p)|ConvertFrom-Json -ErrorAction Stop
 if($r.schema -cne 'dolevi-guard-1'){throw 'Invalid guard schema'}
}
function Start-BridgeGuardRun($Guard,[int]$Issue,[string]$TaskHash,[string]$Base){
 Assert-BridgeGuardReady $Guard
 if($Issue -le 0 -or $TaskHash -cnotmatch '^[a-f0-9]{64}$' -or $Base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid run identity'}
 $r=@{schema='dolevi-run-1';runId=[guid]::NewGuid().ToString('N');issue=$Issue;taskHash=$TaskHash;base=$Base;phase='ACTIVE'}
 Write-BridgeGuardRecord (Join-Path $Guard.state 'active-run.json') $r
 return $r
}
function Stop-BridgeGuardRun($Guard,[ValidateSet('OPERATIONAL_FAILURE','CLEANUP_UNCONFIRMED','REMOTE_AMBIGUITY','REPORT_FAILURE','STATE_FAILURE')][string]$Reason){
 Write-BridgeGuardRecord (Join-Path $Guard.state 'halt.json') @{schema='dolevi-halt-1';reason=$Reason}
 # Never remove active marker.
}
function Complete-BridgeGuardRun($Guard,$Run,[ValidateSet('PASS','STOPPED')][string]$Outcome,[bool]$CleanupConfirmed,[bool]$ReportConfirmed){
 if(-not $CleanupConfirmed -or -not $ReportConfirmed){throw 'Completion not confirmed'}
 if(Test-Path -LiteralPath (Join-Path $Guard.state 'halt.json')){throw 'Guard halted'}
 $p=Join-Path $Guard.state 'active-run.json'
 $f=Get-Item -LiteralPath $p -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 8192){throw 'Invalid active record'}
 $a=[IO.File]::ReadAllText($p)|ConvertFrom-Json -ErrorAction Stop
 if($a.schema -cne 'dolevi-run-1' -or $a.runId -cnotmatch '^[a-f0-9]{32}$' -or $a.runId -cne $Run.runId -or $a.issue -ne $Run.issue -or $a.taskHash -cne $Run.taskHash -or $a.base -cne $Run.base){throw 'Active identity mismatch'}
 Write-BridgeGuardRecord (Join-Path $Guard.state ('results\'+$a.runId+'.json')) @{schema='dolevi-terminal-1';runId=$a.runId;issue=$a.issue;taskHash=$a.taskHash;base=$a.base;outcome=$Outcome;cleanup=$true;reported=$true}
 Remove-Item -LiteralPath $p -ErrorAction Stop
}
