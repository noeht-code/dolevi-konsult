$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeLocalApproval.ps1')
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
 $hash='a'*64;$now=[datetimeoffset]::UtcNow
 [IO.File]::WriteAllText((Join-Path $root 'bridge-pr-smoke.txt'),'WRONG',[Text.Encoding]::ASCII)
 $e=New-BridgeObservedEvidence 99 $hash $base (Get-BridgeFixtureInspection $root $base)
 Reject {Save-BridgeLocalApproval $state $e 'ja' $now} 'Lowercase denied'
 Reject {Save-BridgeLocalApproval $state $e 'NEJ' $now} 'Denial'
 Reject {Read-BridgeLocalApproval $state 99} 'Missing approval'
 $path=Save-BridgeLocalApproval $state $e 'JA' $now
 Check (Test-Path -LiteralPath $path) 'Persisted approval'
 $a=Read-BridgeLocalApproval $state 99
 Check ($a.evidenceDigest -ceq $e.digest) 'Round trip evidence'
 Check ($a.expiresUtc -ceq $now.AddMinutes(15).ToString('o')) 'Round trip expiry'
 Reject {Save-BridgeLocalApproval $state $e 'JA' $now} 'Overwrite rejected'
 Reject {Use-BridgeStoredApproval $root $state $e ('b'*64) $base} 'Changed task rejected'
 Check (Use-BridgeStoredApproval $root $state $e $hash $base) 'Stored approval consumed'
 Reject {Use-BridgeStoredApproval $root $state $e $hash $base} 'Stored replay rejected'
 Remove-Item -LiteralPath $path
 Reject {Save-BridgeLocalApproval $state $e 'JA' $now} 'Recreation rejected'
 [IO.File]::WriteAllText($path,'not json')
 Reject {Read-BridgeLocalApproval $state 99} 'Malformed record rejected'
 Write-Host 'LOCAL APPROVAL TESTS PASS'
}finally{Remove-Item -LiteralPath $temp -Recurse -Force}
