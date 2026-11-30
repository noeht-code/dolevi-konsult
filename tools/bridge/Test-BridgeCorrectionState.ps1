$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCorrectionState.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
function Reject([scriptblock]$Action,[string]$Name){$rejected=$false;try{& $Action | Out-Null}catch{$rejected=$true};Check $rejected $Name}
$root=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[IO.Directory]::CreateDirectory($root)|Out-Null
try{
 $now=[datetimeoffset]::Parse('2026-11-30T12:00:00Z')
 $e=New-BridgeFixtureEvidence 99 ('a'*64) ('b'*40)
 Check ($e.digest -ceq (Get-BridgeEvidenceDigest 99 ('a'*64) ('b'*40))) 'Deterministic evidence'
 $bad=$e.Clone();$bad.testId='OTHER'
 Reject {Assert-BridgeEvidence $bad} 'Changed test identifier'
 $bad=$e.Clone();$bad.digest='c'*64
 Reject {Assert-BridgeEvidence $bad} 'Changed digest'
 Reject {New-BridgeCorrectionApprovalRecord $e 'NEJ' $now} 'No approval'
 $a=New-BridgeCorrectionApprovalRecord $e 'JA' $now
 Reject {Use-BridgeCorrectionApproval $root $e $a ('c'*64) $e.base $now} 'Changed task'
 Reject {Use-BridgeCorrectionApproval $root $e $a $e.taskHash ('c'*40) $now} 'Changed base'
 Reject {Use-BridgeCorrectionApproval $root $e $a $e.taskHash $e.base $now.AddMinutes(16)} 'Expired approval'
 Check (-not (Test-Path (Join-Path $root 'correction-99.consumed'))) 'Invalid approval does not consume'
 Check (Use-BridgeCorrectionApproval $root $e $a $e.taskHash $e.base $now) 'First consumption'
 Reject {Use-BridgeCorrectionApproval $root $e $a $e.taskHash $e.base $now} 'Replay rejected'
 Check ((Get-Content -Raw (Join-Path $root 'correction-99.consumed')) -ceq $e.digest) 'Persistent marker'
 Write-Host 'CORRECTION STATE TESTS PASS'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
