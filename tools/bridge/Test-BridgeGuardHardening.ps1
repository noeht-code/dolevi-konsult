$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ('guard-hardening-'+[guid]::NewGuid())
$g=$null;$count=0
function Check($condition,$name){if(-not $condition){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
function Fresh($name){
 $p=Join-Path $root $name
 [void][IO.Directory]::CreateDirectory((Join-Path $p 'approvals'))
 $x=Enter-BridgeGuard $p
 try{Initialize-BridgeGuard $x;return $x}catch{Exit-BridgeGuard $x;throw}
}
try{
 $g=Fresh 'history'
 $r=Start-BridgeGuardRun $g 1 ('a'*64) ('b'*40)
 foreach($phase in @('APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED','REPORT_CONFIRMED')){Add-BridgeGuardEvent $g $r $phase}
 Complete-BridgeGuardRun $g $r PASS $true $true
 $files=@(Get-ChildItem (Join-Path $g.state 'journal')|Sort-Object Name)
 Check ($files.Count -eq 10) 'Ten durable event records'
 $phases=@($files|ForEach-Object{(Read-BridgeGuardRecord $_.FullName).phase})
 Check (($phases -join ',') -ceq 'RUN_CREATED,APPROVAL_CONSUMED,CODEX_STARTED,CODEX_COMPLETED,INDEPENDENT_TEST_PASS,PUBLICATION_STARTED,PUBLICATION_CONFIRMED,CLEANUP_CONFIRMED,REPORT_CONFIRMED,RUN_COMPLETED') 'Journal order'
 Assert-BridgeGuardReady $g
 Check $true 'Completed history accepted'
 [IO.File]::WriteAllText($files[1].FullName,'{broken')
 Check (Reject {Assert-BridgeGuardReady $g}) 'Corrupt journal blocked'
 Exit-BridgeGuard $g;$g=$null
 $g=Fresh 'missing-state'
 Remove-Item -LiteralPath $g.state -Recurse -Force
 Check (Reject {Assert-BridgeGuardReady $g}) 'Missing state blocked'
 Check (Reject {Initialize-BridgeGuard $g}) 'External install marker prevents reinitialization'
 Exit-BridgeGuard $g;$g=$null
 $g=Fresh 'bad-init'
 [IO.File]::WriteAllText((Join-Path $g.state 'initialized.json'),'{}')
 Check (Reject {Assert-BridgeGuardReady $g}) 'Invalid initialization identity blocked'
 Exit-BridgeGuard $g;$g=$null
 $g=Fresh 'journal-failure'
 $r=Start-BridgeGuardRun $g 2 ('a'*64) ('b'*40)
 $dir=Join-Path $g.state 'journal'
 $held=[IO.File]::Open((Join-Path $dir ($r.runId+'-002.json')),'CreateNew','Write','None')
 try{
 # A conflicting record makes the next journal operation fail closed through validation or write.
 # Force actual write failure by replacing journal directory after releasing the handle below.
 }finally{$held.Dispose()}
 Remove-Item -LiteralPath $dir -Recurse -Force
 [IO.File]::WriteAllText($dir,'not a directory')
 Check (Reject {Add-BridgeGuardEvent $g $r CODEX_STARTED}) 'Unavailable journal rejected'
 Check $g.blocked 'Session latch set'
 Check (Reject {Complete-BridgeGuardRun $g $r PASS $true $true}) 'Completion blocked after journal failure'
 Check (Test-Path -LiteralPath (Join-Path $g.state 'active-run.json')) 'Active marker retained'
 Exit-BridgeGuard $g;$g=$null
 $g=Fresh 'result-failure'
 $r=Start-BridgeGuardRun $g 3 ('a'*64) ('b'*40)
 foreach($phase in @('APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED','REPORT_CONFIRMED')){Add-BridgeGuardEvent $g $r $phase}
 $p=Join-Path $g.state ('results\'+$r.runId+'.json')
 [IO.File]::WriteAllText($p,'collision')
 Check (Reject {Complete-BridgeGuardRun $g $r PASS $true $true}) 'CreateNew result collision rejected'
 Check $g.blocked 'Result write failure latches session'
 Check (Test-Path -LiteralPath (Join-Path $g.state 'active-run.json')) 'Failed result retains active marker'
 Exit-BridgeGuard $g;$g=$null
 $g=Enter-BridgeGuard (Join-Path $root 'result-failure')
 Check (Reject {Assert-BridgeGuardReady $g}) 'Failed result blocks restart'
 Write-Host "GUARD HARDENING TESTS PASS: $count"
}finally{
 if($g){Exit-BridgeGuard $g}
 if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}
}
