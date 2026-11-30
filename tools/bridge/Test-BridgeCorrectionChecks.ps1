$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCorrectionChecks.ps1')
function Assert-Equal($Actual,$Expected,$Name){
 if($Actual -cne $Expected){throw "$Name failed: expected $Expected, got $Actual"}
 Write-Host "$Name PASS"
}
Assert-Equal (Get-BridgeCorrectionDecision 1 'FIXTURE_CONTENT_FAIL') 'AWAIT_CORRECTION_APPROVAL' 'Initial fixture failure'
Assert-Equal (Get-BridgeCorrectionDecision 2 'FIXTURE_CONTENT_FAIL') 'STOPPED' 'Correction failure'
Assert-Equal (Get-BridgeCorrectionDecision 3 'PASS') 'STOPPED' 'Attempt limit'
foreach($x in @('SECURITY_FAIL','SCOPE_FAIL','BASE_FAIL','APPROVAL_FAIL')){
 Assert-Equal (Get-BridgeCorrectionDecision 1 $x) 'STOPPED' $x
}
foreach($x in @('TIMEOUT','CODEX_FAIL','UNKNOWN','')){
 Assert-Equal (Get-BridgeCorrectionDecision 1 $x) 'MANUAL_REVIEW' "Unknown or operational failure: $x"
}
Assert-Equal (Get-BridgeCorrectionDecision 2 'PASS') 'READY_FOR_PUBLICATION_CHECKS' 'Pass requires publication checks'
$now=[datetimeoffset]::Parse('2026-11-30T12:00:00Z')
$e=@{schema='dolevi-correction-evidence-1';attempt=1;issue=15;outcome='FIXTURE_CONTENT_FAIL';scope='bridge-pr-smoke.txt';taskHash=('a'*64);base=('b'*40);digest=('c'*64)}
$a=@{schema='dolevi-correction-approval-1';attempt=2;issue=15;scope=$e.scope;taskHash=$e.taskHash;base=$e.base;evidenceDigest=$e.digest;decision='JA';consumed=$false;expiresUtc=$now.AddMinutes(10).ToString('o')}
Assert-Equal (Test-BridgeCorrectionBinding $e $a $e.taskHash $e.base $now) $true 'Valid binding'
Assert-Equal (Test-BridgeCorrectionBinding $e $null $e.taskHash $e.base $now) $false 'Missing approval'
foreach($pair in @(@{key='attempt';value=3},@{key='issue';value=16},@{key='decision';value='NEJ'},@{key='consumed';value=$true},@{key='evidenceDigest';value=('d'*64)},@{key='scope';value='app.js'},@{key='expiresUtc';value=$now.ToString('o')})){
 $bad=$a.Clone();$bad[$pair.key]=$pair.value
 Assert-Equal (Test-BridgeCorrectionBinding $e $bad $e.taskHash $e.base $now) $false ("Invalid "+$pair.key)
}
Assert-Equal (Test-BridgeCorrectionBinding $e $a ('d'*64) $e.base $now) $false 'Changed task'
Assert-Equal (Test-BridgeCorrectionBinding $e $a $e.taskHash ('d'*40) $now) $false 'Stale base'
Write-Host 'CORRECTION COMPONENT TESTS PASS'
