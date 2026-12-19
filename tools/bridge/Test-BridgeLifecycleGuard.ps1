$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ('guard-test-'+[guid]::NewGuid())
$g=$null;$held=$null;$child=$null;$count=0
function Check($condition,[string]$name){if(-not $condition){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
try{
 [void][IO.Directory]::CreateDirectory((Join-Path $root 'approvals'))
 foreach($p in @('approvals\worker.lock','worker.lock')){
  $held=[IO.File]::Open((Join-Path $root $p),'OpenOrCreate','ReadWrite','None')
  Check (Reject {Enter-BridgeGuard $root}) "Contention: $p"
  $held.Dispose();$held=$null
 }
 $g=Enter-BridgeGuard $root
 Check (Reject {Enter-BridgeGuard $root}) 'Second guard blocked'
 Check (Reject {Assert-BridgeGuardReady $g}) 'Missing state blocked'
 Initialize-BridgeGuard $g
 Check (Reject {Initialize-BridgeGuard $g}) 'Reinitialization blocked'
 Assert-BridgeGuardReady $g
 Check $true 'Initialized state ready'
 $r=Start-BridgeGuardRun $g 1 ('a'*64) ('b'*40)
 Check (Reject {Assert-BridgeGuardReady $g}) 'Active marker blocks next task'
 Check (Reject {Complete-BridgeGuardRun $g $r PASS $false $true}) 'Unconfirmed cleanup rejected'
 Check (Reject {Complete-BridgeGuardRun $g $r PASS $true $false}) 'Unconfirmed report rejected'
 $wrong=$r.Clone();$wrong.runId='c'*32
 Check (Reject {Complete-BridgeGuardRun $g $wrong PASS $true $true}) 'Wrong identity rejected'
 foreach($phase in @('APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED','REPORT_CONFIRMED')){Add-BridgeGuardEvent $g $r $phase}
 Complete-BridgeGuardRun $g $r PASS $true $true
 Check (Test-Path -LiteralPath (Join-Path $g.state ('results\'+$r.runId+'.json'))) 'Terminal result retained'
 Assert-BridgeGuardReady $g
 Check $true 'Confirmed completion permits next task'
 $r=Start-BridgeGuardRun $g 2 ('a'*64) ('b'*40)
 Stop-BridgeGuardRun $g OPERATIONAL_FAILURE
 Check (Reject {Complete-BridgeGuardRun $g $r STOPPED $true $true}) 'Halted run cannot complete'
 Exit-BridgeGuard $g;$g=$null
 $g=Enter-BridgeGuard $root
 Check (Reject {Assert-BridgeGuardReady $g}) 'Halt survives reopening'
 Exit-BridgeGuard $g;$g=$null
 # Separate synthetic state for crash test; no production state touched.
 $crash=Join-Path $root 'crash'
 [void][IO.Directory]::CreateDirectory((Join-Path $crash 'approvals'))
 $g=Enter-BridgeGuard $crash;Initialize-BridgeGuard $g;Exit-BridgeGuard $g;$g=$null
 $source=(Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1').Replace("'","''")
 $safe=$crash.Replace("'","''")
 $code=". '$source'; "+'$g=Enter-BridgeGuard '+ "'$safe'; "+'Start-BridgeGuardRun $g 3 ("a"*64) ("b"*40) | Out-Null; [IO.File]::WriteAllText((Join-Path $g.state "flush-ready"),"READY"); Start-Sleep -Seconds 60'
 $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))
 $child=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList "-NoProfile -EncodedCommand $encoded" -PassThru -WindowStyle Hidden
 $deadline=[datetime]::UtcNow.AddSeconds(15)
 while(-not (Test-Path -LiteralPath (Join-Path $crash 'v060\flush-ready')) -and [datetime]::UtcNow -lt $deadline){Start-Sleep -Milliseconds 100}
 Check (Test-Path -LiteralPath (Join-Path $crash 'v060\flush-ready')) 'Child confirmed marker and journal write completion'
 $child.Kill();$child.WaitForExit()
 $g=Enter-BridgeGuard $crash
 Check (Reject {Assert-BridgeGuardReady $g}) 'Crash marker blocks restart'
 Write-Host "LIFECYCLE GUARD TESTS PASS: $count"
}finally{
 if($child -and -not $child.HasExited){$child.Kill();$child.WaitForExit()}
 if($held){$held.Dispose()}
 if($g){Exit-BridgeGuard $g}
 if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}
}
