$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeObservedEvidence.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
function Reject([scriptblock]$Action,[string]$Name){$rejected=$false;try{& $Action|Out-Null}catch{$rejected=$true};Check $rejected $Name}
function RunGit { & git -C $root @args | Out-Null; if($LASTEXITCODE -ne 0){throw 'Git setup failed'} }
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$root=Join-Path $temp 'repo';$state=Join-Path $temp 'state'
[IO.Directory]::CreateDirectory($root)|Out-Null
[IO.Directory]::CreateDirectory($state)|Out-Null
try{
 RunGit init -q
 RunGit -c user.name=BridgeTest -c user.email=bridge@example.invalid commit --allow-empty -qm baseline
 $base=git -C $root rev-parse HEAD
 if($LASTEXITCODE -ne 0){throw 'Git HEAD failed'}
 $hash='a'*64;$now=[datetimeoffset]::Parse('2026-11-30T12:00:00Z')
 $file=Join-Path $root 'bridge-pr-smoke.txt'
 [IO.File]::WriteAllText($file,'WRONG',[Text.Encoding]::ASCII)
 $e=New-BridgeObservedEvidence 99 $hash $base (Get-BridgeFixtureInspection $root $base)
 Check ($e.digest -cmatch '^[a-f0-9]{64}$') 'Observed digest'
 $bad=$e.Clone();$bad.observedLength=6
 Reject {Assert-BridgeObservedEvidence $bad} 'Altered length'
 $bad=$e.Clone();$bad.observedHash='b'*64
 Reject {Assert-BridgeObservedEvidence $bad} 'Altered content hash'
 Reject {New-BridgeObservedApproval $e 'NEJ' $now} 'No approval'
 $a=New-BridgeObservedApproval $e 'JA' $now
 [IO.File]::WriteAllText($file,'OTHER',[Text.Encoding]::ASCII)
 Reject {Use-BridgeObservedApproval $root $state $e $a $hash $base $now} 'Changed content same length'
 [IO.File]::WriteAllText($file,'DOLEVI BRIDGE PR TEST',[Text.Encoding]::ASCII)
 Reject {Use-BridgeObservedApproval $root $state $e $a $hash $base $now} 'Already passing'
 [IO.File]::WriteAllText($file,'WRONG',[Text.Encoding]::ASCII)
 [IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'extra')
 Reject {Use-BridgeObservedApproval $root $state $e $a $hash $base $now} 'Changed scope'
 Remove-Item -LiteralPath (Join-Path $root 'extra.txt')
 Reject {Use-BridgeObservedApproval $root $state $e $a ('b'*64) $base $now} 'Changed task'
 Reject {Use-BridgeObservedApproval $root $state $e $a $hash $base ($now.AddMinutes(16))} 'Expired approval'
 $bad=$a.Clone();$bad.schema='dolevi-correction-approval-1'
 Reject {Use-BridgeObservedApproval $root $state $e $bad $hash $base $now} 'Legacy approval rejected'
 Check (-not (Test-Path (Join-Path $state 'correction-99.consumed'))) 'Rejections do not consume'
 Check (Use-BridgeObservedApproval $root $state $e $a $hash $base $now) 'Observed approval consumed'
 Check ((Get-Content -Raw (Join-Path $state 'correction-99.consumed')) -ceq $e.digest) 'Marker binds observed digest'
 Reject {Use-BridgeObservedApproval $root $state $e $a $hash $base $now} 'Replay rejected'
 Write-Host 'OBSERVED EVIDENCE TESTS PASS'
}finally{Remove-Item -LiteralPath $temp -Recurse -Force}
