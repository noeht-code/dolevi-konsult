$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeWorkerHost.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ('worker-package-'+[guid]::NewGuid().ToString('N'))
$count=0;$g=$null
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
try{
 foreach($scenario in @('Normal','Injected','PushFailure','WrongRef','WrongPR','CleanupFailure','ReportFailure','WrongReceipt','ProvisionFailure')){
  $dir=Join-Path $root $scenario
  $source=Join-Path $dir 'source';$destination=Join-Path $dir 'destination';$guardRoot=Join-Path $dir 'guard'
  foreach($p in @($source,$destination,(Join-Path $guardRoot 'approvals'),(Join-Path $guardRoot 'claims'))){[void][IO.Directory]::CreateDirectory($p)}
  Invoke-BridgePublicationGit $source 'init -q'|Out-Null
  Invoke-BridgePublicationGit $source '-c user.name=Bridge -c user.email=bridge@example.invalid -c commit.gpgsign=false commit --allow-empty -qm baseline'|Out-Null
  $base=Invoke-BridgePublicationGit $source 'rev-parse HEAD'
  # Copy clean synthetic repository before agent execution.
  Copy-Item -LiteralPath (Join-Path $source '.git') -Destination $destination -Recurse -Force
  $mode='v060-fixture';if($scenario -eq 'Injected'){$mode='v060-fixture-injected'}
  $body=@{schema='dolevi-task-2';taskId='BRIDGE-42';mode=$mode;base=$base;scope='bridge-pr-smoke.txt';fileContent='DOLEVI BRIDGE PR TEST'}|ConvertTo-Json -Compress
  $identity=Get-BridgeTaskIdentity 42 'noeht-code/dolevi-konsult' 'noeht-code' OPEN $body $base
  $g=Enter-BridgeGuard $guardRoot
  Initialize-BridgeGuard $g
  Save-BridgeTaskAuthorization $g $identity JA ([datetime]::UtcNow)
  $script:pushes=0;$script:prs=0;$script:reports=0;$script:executions=0
  $refresh={return $identity}
  $execute={param($w,$phase) $script:executions++;[IO.File]::WriteAllText((Join-Path $w 'bridge-pr-smoke.txt'),'DOLEVI BRIDGE PR TEST',[Text.Encoding]::ASCII);'CODEX_PROTOCOL_PASS'}
  $approve={param($w,$s,$e) Save-BridgeLocalApproval $s $e JA ([datetimeoffset]::UtcNow)}
  $provision={if($scenario -eq 'ProvisionFailure'){throw 'Synthetic provision failure'}}
  $push={
   param($w,$b,$h)
   $script:pushes++
   if($scenario -eq 'PushFailure'){throw 'Synthetic ambiguous push'}
   if($scenario -eq 'WrongRef'){$h='b'*40}
   @{ref="refs/heads/$b";object=@{type='commit';sha=$h}}
  }
  $create={
   param($b,$h,$sha)
   $script:prs++
   @{number=123;draft=($scenario -ne 'WrongPR');state='open';head=@{ref=$b;sha=$h;repo=@{full_name='noeht-code/dolevi-konsult'}};base=@{ref='develop/1.10.0';sha=$sha;repo=@{full_name='noeht-code/dolevi-konsult'}}}
  }
  $report={param($summary) $script:reports++;if($scenario -eq 'ReportFailure'){throw 'Synthetic report failure'};@{schema='dolevi-report-receipt-1';runId=$summary.runId;issue=$summary.issue;author='noeht-code';commentId=123;bodySha256=$(if($scenario -eq 'WrongReceipt'){'d'*64}else{Get-BridgeReportDigest $summary})}}
  $cleanup={param($a,$b) if($scenario -eq 'CleanupFailure'){throw 'Synthetic cleanup failure'};Remove-Item -LiteralPath $a,$b -Recurse -Force;'CLEANUP_CONFIRMED'}
  $result=Invoke-BridgeWorkerTask $g $identity $source $destination $refresh $execute $approve $push $create $report $cleanup $provision
  Write-Host ('DIAGNOSTIC '+$scenario+' '+($result|ConvertTo-Json -Compress)+' calls='+$script:executions+','+$script:pushes+','+$script:prs+','+$script:reports)
  $success=$scenario -in @('Normal','Injected')
  Check (($result.status -ceq 'PASS') -eq $success) "$scenario status"
  $expectedExec=1;if($scenario -eq 'Injected'){$expectedExec=2};if($scenario -eq 'ProvisionFailure'){$expectedExec=0}
  Check ($script:executions -eq $expectedExec) "$scenario execution count"
  Check ($script:pushes -eq [int]($scenario -ne 'ProvisionFailure')) "$scenario push count"
  Check ($script:prs -eq [int]($scenario -notin @('ProvisionFailure','PushFailure','WrongRef'))) "$scenario PR count"
  Check ($script:reports -eq [int]($scenario -in @('Normal','Injected','ReportFailure','WrongReceipt'))) "$scenario report count"
  Check ((Test-Path -LiteralPath (Join-Path $g.state 'active-run.json')) -eq (-not $success)) "$scenario active marker"
  if($success){Assert-BridgeGuardReady $g;Check $true "$scenario ready after completion"}
  else{Check (Reject {Assert-BridgeGuardReady $g}) "$scenario blocked after failure"}
   Exit-BridgeGuard $g;$g=$null
  $g=Enter-BridgeGuard $guardRoot
  if($success){Assert-BridgeGuardReady $g;Check $true "$scenario restart ready"}
  else{Check (Reject {Assert-BridgeGuardReady $g}) "$scenario restart blocked"}
  Check (Reject {Save-BridgeTaskAuthorization $g $identity JA ([datetime]::UtcNow)}) "$scenario replay rejected"
  Exit-BridgeGuard $g;$g=$null
 }
 Write-Host "WORKER PACKAGE TESTS PASS: $count"
}finally{
 if($g){Exit-BridgeGuard $g}
 if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}
}
