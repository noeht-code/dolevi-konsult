$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeWorker.ps1')
$count=0
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{if($_.Exception.Message -cne 'REPORT_UNCONFIRMED'){throw};return $true}}
$s=@{schema='dolevi-result-2';issue=42;taskHash=('a'*64);runId=('b'*32);status='PASS';branch=('bridge/v060-pilot-42-'+('b'*32));head=('c'*40);pr=7;attempts=1;cleanup=$true}
$r=@{schema='dolevi-report-receipt-1';runId=$s.runId;issue=42;author='noeht-code';commentId=[long]123;bodySha256=(Get-BridgeReportDigest $s)}
Assert-BridgeReportReceipt $r $s
Check $true 'Valid receipt accepted'
$restored=ConvertFrom-Json -InputObject (ConvertTo-Json -InputObject $s -Compress)
Check ((Get-BridgeReportDigest $restored) -ceq $r.bodySha256) 'Digest survives JSON roundtrip'
foreach($key in @('head','taskHash','pr','attempts','cleanup')){
 $changed=$s.Clone()
 switch($key){'head'{$changed.head='d'*40};'taskHash'{$changed.taskHash='d'*64};'pr'{$changed.pr=8};'attempts'{$changed.attempts=2};'cleanup'{$changed.cleanup=$false}}
 Check (Reject {Assert-BridgeReportReceipt $r $changed}) "Changed report $key rejected"
}
foreach($case in @(@{key='author';value='other'},@{key='commentId';value=0},@{key='commentId';value='123'},@{key='runId';value=('d'*32)},@{key='issue';value=43},@{key='bodySha256';value=('d'*64)},@{key='schema';value='old'})){
 $changed=$r.Clone();$changed[$case.key]=$case.value
 Check (Reject {Assert-BridgeReportReceipt $changed $s}) "Invalid receipt $($case.key) rejected"
}
Check (Reject {Assert-BridgeReportReceipt 'REPORT_CONFIRMED' $s}) 'Legacy status rejected'
Write-Host "REPORT RECEIPT TESTS PASS: $count"
