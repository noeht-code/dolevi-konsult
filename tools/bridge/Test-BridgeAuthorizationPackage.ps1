$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeTrustedRunner.ps1')
$root=Join-Path ([IO.Path]::GetTempPath()) ('auth-package-'+[guid]::NewGuid())
$count=0;$g=$null
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
function GitChecked($dir,[string[]]$argsList){
 $out=& git -C $dir @argsList
 if($LASTEXITCODE -ne 0){throw 'Fixture git failed'}
 return $out
}
try{
 foreach($scenario in @('Normal','Injected','Denied','Changed','Expired','Claimed','Operational')){
  $dir=Join-Path $root $scenario
  $workspace=Join-Path $dir 'workspace'
  $guardRoot=Join-Path $dir 'guard'
  foreach($p in @($workspace,(Join-Path $guardRoot 'approvals'),(Join-Path $guardRoot 'claims'))){[void][IO.Directory]::CreateDirectory($p)}
  GitChecked $workspace @('init','-q')|Out-Null
  GitChecked $workspace @('-c','core.hooksPath=NUL','-c','user.name=Bridge','-c','user.email=bridge@example.invalid','commit','--allow-empty','-qm','baseline')|Out-Null
  $base=GitChecked $workspace @('rev-parse','HEAD')
  $mode='v060-fixture';if($scenario -in @('Injected','Denied')){$mode='v060-fixture-injected'}
  $body=@{schema='dolevi-task-2';taskId='BRIDGE-42';mode=$mode;base=$base;scope='bridge-pr-smoke.txt';fileContent='DOLEVI BRIDGE PR TEST'}|ConvertTo-Json -Compress
  $envelope=@{number=42;body=$body;user=@{login='noeht-code'};state='open';repository_url='https://api.github.com/repos/noeht-code/dolevi-konsult'}
  $ref=@{ref='refs/heads/develop/1.10.0';object=@{type='commit';sha=$base}}|ConvertTo-Json -Depth 4 -Compress
  $json=$envelope|ConvertTo-Json -Depth 4 -Compress
  $identity=Convert-BridgeRemoteIdentity 42 $json $ref
  if($scenario -eq 'Normal'){
   Check ($identity.base -ceq $base) 'Remote envelope accepted'
   Check (Reject {Convert-BridgeRemoteIdentity 43 $json $ref}) 'Remote wrong issue rejected'
   Check (Reject {Convert-BridgeRemoteIdentity 42 $json ($ref.Replace('develop/1.10.0','other'))}) 'Remote wrong ref rejected'
   Check (Reject {Convert-BridgeRemoteIdentity 42 '{broken' $ref}) 'Malformed remote rejected'
   Check (Reject {Convert-BridgeRemoteIdentity 42 ($json.Replace('noeht-code/dolevi-konsult','other/repo')) $ref}) 'Wrong remote repository rejected'
  }
  $g=Enter-BridgeGuard $guardRoot
  Initialize-BridgeGuard $g
  Check (Reject {Save-BridgeTaskAuthorization $g $identity NEJ ([datetime]::UtcNow)}) "$scenario denial cannot save"
  $now=[datetime]::UtcNow
  if($scenario -eq 'Expired'){$now=$now.AddMinutes(-16)}
  Save-BridgeTaskAuthorization $g $identity JA $now
  if($scenario -eq 'Claimed'){[IO.File]::WriteAllText((Get-BridgeTaskClaimPath $g $identity),'legacy claim')}
  $script:calls=0
  $refresh={
   if($scenario -eq 'Changed'){$other=$identity.Clone();$other.taskHash='b'*64;return $other}
   return $identity
  }
  $execute={
   param($w,$phase)
   $script:calls++
   if($scenario -eq 'Operational'){throw 'Synthetic failure'}
   [IO.File]::WriteAllText((Join-Path $w 'bridge-pr-smoke.txt'),'DOLEVI BRIDGE PR TEST',[Text.Encoding]::ASCII)
   return 'CODEX_PROTOCOL_PASS'
  }
  $approve={
   param($w,$s,$e)
   if($scenario -eq 'Denied'){throw 'Correction not approved'}
   Save-BridgeLocalApproval $s $e JA ([datetime]::UtcNow)
  }
  $result=Invoke-BridgeTrustedRunner $g $identity $workspace $refresh $execute $approve
  $expectedCalls=0
  if($scenario -in @('Normal','Denied','Operational')){$expectedCalls=1}
  if($scenario -eq 'Injected'){$expectedCalls=2}
  Check ($script:calls -eq $expectedCalls) "$scenario exact execution count"
  $expectedStatus='MANUAL_REVIEW'
  if($scenario -in @('Normal','Injected')){$expectedStatus='READY_FOR_PUBLICATION_CHECKS'}
  Check ($result.status -ceq $expectedStatus -and -not $result.publication) "$scenario terminal status and no publication"
  if($expectedCalls -gt 0){
   Check (Test-Path -LiteralPath ((Get-BridgeTaskApprovalPath $g $identity)+'.consumed')) "$scenario approval consumed"
   Check (Test-Path -LiteralPath (Get-BridgeTaskClaimPath $g $identity)) "$scenario claim retained"
   Check (Test-Path -LiteralPath (Join-Path $g.state 'active-run.json')) "$scenario active marker retained"
   Check (Reject {Assert-BridgeGuardReady $g}) "$scenario next task blocked"
  }else{
   Check (-not (Test-Path -LiteralPath ((Get-BridgeTaskApprovalPath $g $identity)+'.consumed'))) "$scenario no consumption"
  }
  Exit-BridgeGuard $g;$g=$null
 }
 Write-Host "AUTHORIZATION PACKAGE TESTS PASS: $count"
}finally{
 if($g){Exit-BridgeGuard $g}
 if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}
}
