$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLifecycleGuard.ps1')
$count=0
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{if($_.Exception.Message -cne 'INVALID_PHASE_TRANSITION'){throw};return $true}}
$normal=@('RUN_CREATED','APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED','REPORT_CONFIRMED','RUN_COMPLETED')
$corrected=@($normal[0..3])+@('FIXTURE_CONTENT_FAIL','AWAIT_CORRECTION_APPROVAL','CORRECTION_APPROVED','CORRECTION_STARTED','CODEX_COMPLETED')+@($normal[4..9])
Assert-BridgePhasePrefix $normal
Check $true 'Normal sequence accepted'
Assert-BridgePhasePrefix $corrected
Check $true 'Corrected sequence accepted'
Check (Reject {Assert-BridgePhasePrefix (@($normal[0..3])+@('PUBLICATION_STARTED'))}) 'Premature publication rejected'
Check (Reject {Assert-BridgePhasePrefix (@($normal[0..7])+@('RUN_COMPLETED'))}) 'Completion without report rejected'
Check (Reject {Assert-BridgePhasePrefix (@($corrected[0..5])+@('CORRECTION_STARTED'))}) 'Correction without approval rejected'
Check (Reject {Assert-BridgePhasePrefix (@($corrected[0..8])+@('FIXTURE_CONTENT_FAIL'))}) 'Second correction rejected'
Check (Reject {Assert-BridgePhasePrefix (@($normal[0..2])+@('CODEX_STARTED'))}) 'Duplicate execution rejected'
Check (Reject {Assert-BridgePhasePrefix (@($normal)+@('RUN_COMPLETED'))}) 'Post-terminal event rejected'
$root=Join-Path ([IO.Path]::GetTempPath()) ('phase-tests-'+[guid]::NewGuid().ToString('N'))
$g=$null
try{
 [void][IO.Directory]::CreateDirectory((Join-Path $root 'approvals'))
 $g=Enter-BridgeGuard $root
 Initialize-BridgeGuard $g
 $run=Start-BridgeGuardRun $g 1 ('a'*64) ('b'*40)
 Check (Reject {Add-BridgeGuardEvent $g $run PUBLICATION_STARTED}) 'Live premature publication rejected'
 Check $g.blocked 'Session blocked'
 Check (@(Get-ChildItem -LiteralPath (Join-Path $g.state 'journal')).Count -eq 1) 'Rejected event not persisted'
 Check (Test-Path -LiteralPath (Join-Path $g.state 'active-run.json')) 'Active marker retained'
 Exit-BridgeGuard $g;$g=$null
 $g=Enter-BridgeGuard $root
 $blocked=$false
 try{Assert-BridgeGuardReady $g}catch{$blocked=$true}
 Check $blocked 'Restart blocked'
}finally{if($g){Exit-BridgeGuard $g};if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}}
Write-Host "PHASE TRANSITION TESTS PASS: $count"
