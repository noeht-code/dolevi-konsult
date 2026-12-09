$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeSimulatedLoop.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
$cases=@(
 @{n='Pass';s='READY_FOR_PUBLICATION_CHECKS';a=1;c=$false},
 @{n='Correct';s='READY_FOR_PUBLICATION_CHECKS';a=2;c=$true},
 @{n='Deny';s='STOPPED';a=1;c=$false},
 @{n='RepeatFailure';s='STOPPED';a=2;c=$true},
 @{n='ScopeFailure';s='STOPPED';a=1;c=$false},
 @{n='ChangedEvidence';s='STOPPED';a=1;c=$false},
 @{n='OperationalFailure';s='MANUAL_REVIEW';a=1;c=$false},
 @{n='CorrectionScopeFailure';s='STOPPED';a=2;c=$true},
 @{n='CorrectionOperationalFailure';s='MANUAL_REVIEW';a=2;c=$true},
 @{n='ExpiredApproval';s='STOPPED';a=1;c=$false},
 @{n='ChangedTask';s='STOPPED';a=1;c=$false}
)
foreach($case in $cases){
 $r=Invoke-BridgeSimulatedLoop $case.n
 Check ($r.status -ceq $case.s -and $r.attempts -eq $case.a -and $r.consumed -eq $case.c -and $r.cleanup -and -not $r.publication) $case.n
 if($case.n -eq 'Correct'){
  Check (($r.history -join ',') -ceq 'INITIAL_RUNNING,FIXTURE_CONTENT_FAIL,AWAIT_CORRECTION_APPROVAL,CORRECTION_RUNNING,PASS') 'Correct transition order'
 }
}
Write-Host 'SIMULATED LOOP TESTS PASS'
