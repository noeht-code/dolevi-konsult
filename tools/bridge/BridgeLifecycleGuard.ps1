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
  @{root=$Root;state=(Join-Path $Root 'v060');locks=$locks;blocked=$false}
 }catch{foreach($l in $locks){$l.Dispose()};throw}
}
function Exit-BridgeGuard($Guard){
 for($i=$Guard.locks.Count-1;$i -ge 0;$i--){$Guard.locks[$i].Dispose()}
}
function Initialize-BridgeGuard($Guard){
 # Explicit attended caller authorization required. Never call on normal startup.
 if($Guard.blocked -or (Test-Path -LiteralPath $Guard.state) -or (Test-Path -LiteralPath (Join-Path $Guard.root 'v060-install.json'))){throw 'State already exists; no reinitialization'}
 try{
 $id=[guid]::NewGuid().ToString('N')
 Write-BridgeGuardRecord (Join-Path $Guard.root 'v060-install.json') @{schema='dolevi-install-1';id=$id}
 [void][IO.Directory]::CreateDirectory($Guard.state)
 foreach($n in @('approvals','corrections','results','journal')){[void][IO.Directory]::CreateDirectory((Join-Path $Guard.state $n))}
 Write-BridgeGuardRecord (Join-Path $Guard.state 'initialized.json') @{schema='dolevi-guard-2';id=$id}
 }catch{$Guard.blocked=$true;throw}
}
function Assert-BridgeGuardReady($Guard){
 if($Guard.blocked){throw 'Guard session blocked'}
 Assert-BridgeGuardDirectory $Guard.state
 foreach($n in @('approvals','corrections','results','journal')){Assert-BridgeGuardDirectory (Join-Path $Guard.state $n)}
 foreach($n in @('active-run.json','halt.json')){if(Test-Path -LiteralPath (Join-Path $Guard.state $n)){throw 'Guard blocked; manual review required'}}
 $p=Join-Path $Guard.state 'initialized.json'
 $f=Get-Item -LiteralPath $p -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 8192){throw 'Invalid initialization record'}
 $r=[IO.File]::ReadAllText($p)|ConvertFrom-Json -ErrorAction Stop
 $install=Read-BridgeGuardRecord (Join-Path $Guard.root 'v060-install.json')
 if($r.schema -cne 'dolevi-guard-2' -or $r.id -cnotmatch '^[a-f0-9]{32}
}
function Start-BridgeGuardRun($Guard,[int]$Issue,[string]$TaskHash,[string]$Base){
 Assert-BridgeGuardReady $Guard
 if($Issue -le 0 -or $TaskHash -cnotmatch '^[a-f0-9]{64}$' -or $Base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid run identity'}
 $r=@{schema='dolevi-run-1';runId=[guid]::NewGuid().ToString('N');issue=$Issue;taskHash=$TaskHash;base=$Base;phase='ACTIVE'}
 try{
  Write-BridgeGuardRecord (Join-Path $Guard.state 'active-run.json') $r
  Add-BridgeGuardEvent $Guard $r RUN_CREATED
 }catch{$Guard.blocked=$true;throw}
 return $r
}
function Stop-BridgeGuardRun($Guard,[ValidateSet('OPERATIONAL_FAILURE','CLEANUP_UNCONFIRMED','REMOTE_AMBIGUITY','REPORT_FAILURE','STATE_FAILURE')][string]$Reason){
 $Guard.blocked=$true
 Write-BridgeGuardRecord (Join-Path $Guard.state 'halt.json') @{schema='dolevi-halt-1';reason=$Reason}
 # Never remove active marker.
}
function Complete-BridgeGuardRun($Guard,$Run,[ValidateSet('PASS','STOPPED')][string]$Outcome,[bool]$CleanupConfirmed,[bool]$ReportConfirmed){
 if($Guard.blocked){throw 'Guard session blocked'}
 if(-not $CleanupConfirmed -or -not $ReportConfirmed){throw 'Completion not confirmed'}
 if(Test-Path -LiteralPath (Join-Path $Guard.state 'halt.json')){throw 'Guard halted'}
 $p=Join-Path $Guard.state 'active-run.json'
 $f=Get-Item -LiteralPath $p -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 8192){throw 'Invalid active record'}
 $a=[IO.File]::ReadAllText($p)|ConvertFrom-Json -ErrorAction Stop
 if($a.schema -cne 'dolevi-run-1' -or $a.runId -cnotmatch '^[a-f0-9]{32}$' -or $a.runId -cne $Run.runId -or $a.issue -ne $Run.issue -or $a.taskHash -cne $Run.taskHash -or $a.base -cne $Run.base){throw 'Active identity mismatch'}
 try{
 Add-BridgeGuardEvent $Guard $Run RUN_COMPLETED
 Write-BridgeGuardRecord (Join-Path $Guard.state ('results\'+$a.runId+'.json')) @{schema='dolevi-terminal-1';runId=$a.runId;issue=$a.issue;taskHash=$a.taskHash;base=$a.base;outcome=$Outcome;cleanup=$true;reported=$true}
 Remove-Item -LiteralPath $p -ErrorAction Stop
 }catch{$Guard.blocked=$true;throw}
}
 -or $install.schema -cne 'dolevi-install-1' -or $install.id -cne $r.id){throw 'Invalid guard identity'}
 Assert-BridgeGuardHistory $Guard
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

function Read-BridgeGuardRecord([string]$Path){
 $f=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 8192 -or $f.Length -eq 0){throw 'Invalid record file'}
 $r=[IO.File]::ReadAllText($Path)|ConvertFrom-Json -ErrorAction Stop
 if($null -eq $r -or $r -isnot [pscustomobject]){throw 'Invalid record object'}
 return $r
}
function Add-BridgeGuardEvent($Guard,$Run,[ValidateSet('RUN_CREATED','APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','FIXTURE_CONTENT_FAIL','AWAIT_CORRECTION_APPROVAL','CORRECTION_APPROVED','CORRECTION_STARTED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED','RUN_COMPLETED')][string]$Phase){
 try{
  if($Guard.blocked -or (Test-Path -LiteralPath (Join-Path $Guard.state 'halt.json'))){throw 'Guard blocked'}
  $a=Read-BridgeGuardRecord (Join-Path $Guard.state 'active-run.json')
  if($a.schema -cne 'dolevi-run-1' -or $a.runId -cnotmatch '^[a-f0-9]{32}$' -or $a.runId -cne $Run.runId -or $a.issue -ne $Run.issue -or $a.taskHash -cne $Run.taskHash -or $a.base -cne $Run.base){throw 'Journal identity mismatch'}
  $dir=Join-Path $Guard.state 'journal'
  Assert-BridgeGuardDirectory $dir
  $files=@(Get-ChildItem -LiteralPath $dir -Force -Filter ($a.runId+'-*.json')|Sort-Object Name)
  if($files.Count -ge 64){throw 'Journal limit'}
  if(($files.Count -eq 0) -ne ($Phase -ceq 'RUN_CREATED')){throw 'Invalid journal start'}
  for($i=0;$i -lt $files.Count;$i++){
   $expected='{0}-{1:D3}.json' -f $a.runId,($i+1)
   $old=Read-BridgeGuardRecord $files[$i].FullName
   if($files[$i].Name -cne $expected -or $old.schema -cne 'dolevi-event-1' -or $old.runId -cne $a.runId -or $old.seq -ne ($i+1) -or $old.phase -ceq 'RUN_COMPLETED' -or (($i -eq 0) -ne ($old.phase -ceq 'RUN_CREATED'))){throw 'Invalid existing journal'}
  }
  $seq=$files.Count+1
  $name='{0}-{1:D3}.json' -f $a.runId,$seq
  Write-BridgeGuardRecord (Join-Path $dir $name) @{schema='dolevi-event-1';runId=$a.runId;seq=$seq;phase=$Phase;utc=[datetime]::UtcNow.ToString('o')}
 }catch{$Guard.blocked=$true;throw}
}
function Assert-BridgeGuardHistory($Guard){
 $journal=Join-Path $Guard.state 'journal'
 $results=Join-Path $Guard.state 'results'
 $groups=@{}
 foreach($f in @(Get-ChildItem -LiteralPath $journal -Force|Sort-Object Name)){
  if($f.Name -cnotmatch '^([a-f0-9]{32})-([0-9]{3})\.json$'){throw 'Invalid journal filename'}
  $id=$Matches[1];$seq=[int]$Matches[2]
  $e=Read-BridgeGuardRecord $f.FullName
  if(-not $groups.ContainsKey($id)){$groups[$id]=@()}
  $events=$groups[$id]
  if($seq -ne ($events.Count+1) -or $seq -gt 64 -or $e.schema -cne 'dolevi-event-1' -or $e.runId -cne $id -or $e.seq -ne $seq -or $e.phase -cnotmatch '^(RUN_CREATED|APPROVAL_CONSUMED|CODEX_STARTED|CODEX_COMPLETED|FIXTURE_CONTENT_FAIL|AWAIT_CORRECTION_APPROVAL|CORRECTION_APPROVED|CORRECTION_STARTED|INDEPENDENT_TEST_PASS|PUBLICATION_STARTED|PUBLICATION_CONFIRMED|CLEANUP_CONFIRMED|RUN_COMPLETED)$' -or [string]::IsNullOrWhiteSpace($e.utc)){throw 'Invalid journal event'}
  if(($seq -eq 1) -ne ($e.phase -ceq 'RUN_CREATED') -or ($events.Count -gt 0 -and $events[-1] -ceq 'RUN_COMPLETED')){throw 'Invalid journal sequence'}
  $groups[$id]=@($events)+@($e.phase)
 }
 foreach($f in @(Get-ChildItem -LiteralPath $results -Force)){
  if($f.Name -cnotmatch '^([a-f0-9]{32})\.json$'){throw 'Invalid result filename'}
  $id=$Matches[1];$r=Read-BridgeGuardRecord $f.FullName
  if(-not $groups.ContainsKey($id) -or $groups[$id][-1] -cne 'RUN_COMPLETED' -or $r.schema -cne 'dolevi-terminal-1' -or $r.runId -cne $id -or $r.issue -le 0 -or $r.taskHash -cnotmatch '^[a-f0-9]{64}$' -or $r.base -cnotmatch '^[a-f0-9]{40}$' -or $r.outcome -cnotmatch '^(PASS|STOPPED)$' -or $r.cleanup -isnot [bool] -or -not $r.cleanup -or $r.reported -isnot [bool] -or -not $r.reported){throw 'Invalid terminal history'}
  [void]$groups.Remove($id)
 }
 if($groups.Count -ne 0){throw 'Unreconciled journal'}
}
