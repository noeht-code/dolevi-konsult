$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeFixtureInspection.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
function RunGit { & git -C $root @args | Out-Null; if($LASTEXITCODE -ne 0){throw 'Git setup failed'} }
$root=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[IO.Directory]::CreateDirectory($root)|Out-Null
try{
 RunGit init -q
 RunGit -c user.name=BridgeTest -c user.email=bridge@example.invalid commit --allow-empty -qm baseline
 $base=git -C $root rev-parse HEAD
 if($LASTEXITCODE -ne 0){throw 'Git HEAD failed'}
 $file=Join-Path $root 'bridge-pr-smoke.txt'
 Check ((Get-BridgeFixtureInspection $root $base).outcome -ceq 'SCOPE_FAIL') 'Missing fixture'
 [IO.File]::WriteAllText($file,'DOLEVI BRIDGE PR TEST',[Text.Encoding]::ASCII)
 Check ((Get-BridgeFixtureInspection $root $base).outcome -ceq 'PASS') 'Correct fixture'
 [IO.File]::WriteAllText($file,'WRONG',[Text.Encoding]::ASCII)
 $a=Get-BridgeFixtureInspection $root $base
 Check ($a.outcome -ceq 'FIXTURE_CONTENT_FAIL') 'Wrong content'
 Check ($a.observedLength -eq 5 -and $a.observedHash -cmatch '^[a-f0-9]{64}$') 'Observed evidence'
 [IO.File]::WriteAllText($file,'OTHER',[Text.Encoding]::ASCII)
 $b=Get-BridgeFixtureInspection $root $base
 Check ($a.observedHash -cne $b.observedHash) 'Different content different digest'
 [IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'extra')
 Check ((Get-BridgeFixtureInspection $root $base).outcome -ceq 'SCOPE_FAIL') 'Extra file'
 Remove-Item -LiteralPath (Join-Path $root 'extra.txt')
 Check ((Get-BridgeFixtureInspection $root ('0'*40)).outcome -ceq 'BASE_FAIL') 'Wrong base'
 [IO.File]::WriteAllText($file,('x'*4097))
 Check ((Get-BridgeFixtureInspection $root $base).outcome -ceq 'SECURITY_FAIL') 'Oversized fixture'
 RunGit add bridge-pr-smoke.txt
 Check ((Get-BridgeFixtureInspection $root $base).outcome -ceq 'SCOPE_FAIL') 'Staged fixture'
 Write-Host 'FIXTURE INSPECTION TESTS PASS'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
