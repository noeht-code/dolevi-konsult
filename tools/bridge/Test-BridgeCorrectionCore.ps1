$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCorrectionCore.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
foreach($scenario in @('Pass','Correct','Deny','Repeat','Scope','Protocol','CorrectionProtocol','ChangedTask','Dirty','ChangedEvidence')){
 $temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
 $root=Join-Path $temp 'repo';$state=Join-Path $temp 'state'
 [IO.Directory]::CreateDirectory($root)|Out-Null
 [IO.Directory]::CreateDirectory($state)|Out-Null
 try{
  git -C $root init -q
  if($LASTEXITCODE -ne 0){throw 'init failed'}
  git -C $root -c user.name=BridgeTest -c user.email=bridge@example.invalid commit --allow-empty -qm baseline
  if($LASTEXITCODE -ne 0){throw 'commit failed'}
  $base=git -C $root rev-parse HEAD
  $hash='a'*64
  $ctx=@{calls=0;refresh=0;marker=$false}
  if($scenario -eq 'Dirty'){[IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'extra')}
  $execute={
   param($r,$p)
   $ctx.calls++
   if($p -eq 'Correction'){$ctx.marker=Test-Path -LiteralPath (Join-Path $state 'correction-99.consumed')}
   if($scenario -eq 'Protocol' -or ($scenario -eq 'CorrectionProtocol' -and $p -eq 'Correction')){return 'FAIL'}
   $content='WRONG'
   if($scenario -eq 'Pass' -or ($p -eq 'Correction' -and $scenario -ne 'Repeat')){$content='DOLEVI BRIDGE PR TEST'}
   [IO.File]::WriteAllText((Join-Path $r 'bridge-pr-smoke.txt'),$content,[Text.Encoding]::ASCII)
   if($scenario -eq 'Scope'){[IO.File]::WriteAllText((Join-Path $r 'extra.txt'),'extra')}
   return 'CODEX_PROTOCOL_PASS'
  }
  $approve={
   param($r,$s,$e)
   if($scenario -eq 'Deny'){throw 'Denied'}
   Save-BridgeLocalApproval $s $e 'JA' ([datetimeoffset]::UtcNow)|Out-Null
   if($scenario -eq 'ChangedEvidence'){[IO.File]::WriteAllText((Join-Path $r 'bridge-pr-smoke.txt'),'OTHER')}
  }
  $refresh={
   $ctx.refresh++
   $h=$hash
   if($scenario -eq 'ChangedTask' -and $ctx.refresh -gt 1){$h='b'*64}
   @{taskHash=$h;base=$base}
  }
  $result=Invoke-BridgeCorrectionCore $root $state 99 $hash $base $execute $approve $refresh
  $expected='STOPPED';$calls=1
  if($scenario -in @('Pass','Correct')){$expected='READY_FOR_PUBLICATION_CHECKS'}
  if($scenario -in @('Protocol','CorrectionProtocol')){$expected='MANUAL_REVIEW'}
  if($scenario -in @('Correct','Repeat','CorrectionProtocol')){$calls=2}
  if($scenario -eq 'Dirty'){$calls=0}
  Check ($result.status -ceq $expected -and $result.attempts -eq $calls -and $ctx.calls -eq $calls -and $result.consumed -eq ($calls -eq 2)) $scenario
  if($calls -eq 2){Check $ctx.marker "$scenario consumed before execution"}
 }finally{Remove-Item -LiteralPath $temp -Recurse -Force}
}
Write-Host 'CORRECTION CORE TESTS PASS'
