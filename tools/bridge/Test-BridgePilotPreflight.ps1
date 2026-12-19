$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ('pilot-preflight-'+[guid]::NewGuid().ToString('N'))
$g=$null;$count=0
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
try{
 [void][IO.Directory]::CreateDirectory((Join-Path $root 'approvals'))
 $g=Enter-BridgeGuard $root
 Initialize-BridgeGuard $g
 Assert-BridgePilotHistory $g
 Check $true 'Empty pilot history accepted'
 $run=Start-BridgeGuardRun $g 42 ('a'*64) ('b'*40)
 Check (Reject {Assert-BridgePilotHistory $g}) 'Active run rejected'
 foreach($phase in @('APPROVAL_CONSUMED','CODEX_STARTED','CODEX_COMPLETED','INDEPENDENT_TEST_PASS','PUBLICATION_STARTED','PUBLICATION_CONFIRMED','CLEANUP_CONFIRMED')){Add-BridgeGuardEvent $g $run $phase}
 $id=$run.runId;$branch='bridge/v060-pilot-42-'+$id;$head='c'*40
 Write-BridgeGuardRecord (Join-Path $g.state "publication-$id.json") @{runId=$id;branch=$branch;head=$head;base=$run.base}
 Write-BridgeGuardRecord (Join-Path $g.state "pr-intent-$id.json") @{runId=$id;branch=$branch;head=$head;base=$run.base}
 Write-BridgeGuardRecord (Join-Path $g.state "publication-receipt-$id.json") @{runId=$id;branch=$branch;head=$head;pr=123;draft=$true}
 $summary=@{schema='dolevi-result-2';runId=$id;branch=$branch;head=$head;pr=123;issue=42;taskHash=$run.taskHash;status='PASS';attempts=1;cleanup=$true}
 Write-BridgeGuardRecord (Join-Path $g.state "report-intent-$id.json") $summary
 Write-BridgeGuardRecord (Join-Path $g.state "report-receipt-$id.json") @{schema='dolevi-report-receipt-1';runId=$id;issue=42;author='noeht-code';commentId=123;bodySha256=(Get-BridgeReportDigest $summary)}
 Add-BridgeGuardEvent $g $run REPORT_CONFIRMED
 Write-BridgeGuardRecord (Join-Path $g.state "workspace-$id.json") @{runId=$id;source=(Join-Path $root ('agent-'+$id));destination=(Join-Path $root ('publication-'+$id))}
 Complete-BridgeGuardRun $g $run PASS $true $true
 Assert-BridgePilotHistory $g
 Check $true 'Complete normal history accepted'
 $p=Join-Path $g.state "report-receipt-$id.json"
 $original=[IO.File]::ReadAllText($p)
 Remove-Item -LiteralPath $p
 Check (Reject {Assert-BridgePilotHistory $g}) 'Missing receipt rejected'
 [IO.File]::WriteAllText($p,$original)
 [IO.File]::WriteAllText($p,($original.Replace('noeht-code','other')))
 Check (Reject {Assert-BridgePilotHistory $g}) 'Unconfirmed receipt rejected'
 [IO.File]::WriteAllText($p,$original)
 $extra=Join-Path $g.state 'publication-intent.json'
 Write-BridgeGuardRecord $extra @{runId=$id}
 Check (Reject {Assert-BridgePilotHistory $g}) 'Orphan intent rejected'
 Remove-Item -LiteralPath $extra
 $event=Join-Path $g.state ("journal\"+$id+'-003.json')
 $original=[IO.File]::ReadAllText($event)
 [IO.File]::WriteAllText($event,$original.Replace('CODEX_STARTED','CORRECTION_STARTED'))
 Check (Reject {Assert-BridgePilotHistory $g}) 'Wrong phase order rejected'
 [IO.File]::WriteAllText($event,$original)
 $old=$env:GIT_DIR
 try{$env:GIT_DIR='synthetic';Check (Reject {Assert-BridgePilotEnvironment $PSScriptRoot}) 'Git environment override rejected'}finally{$env:GIT_DIR=$old}
 Assert-BridgePilotHistory $g
 Check $true 'Restored history accepted'
 Write-Host "PILOT PREFLIGHT TESTS PASS: $count"
}finally{if($g){Exit-BridgeGuard $g};if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}}
