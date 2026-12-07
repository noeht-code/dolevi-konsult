param([Parameter(Mandatory=$true)][string]$ExpectedRevision,[Parameter(Mandatory=$true)][string]$CodexVersion)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
Assert-BridgePilotEnvironment $PSScriptRoot $CodexVersion
Invoke-BridgeIsolatedGitEnvironment {
 Assert-BridgeIsolatedGitConfig $PSScriptRoot
 Assert-BridgeTrustedRevision $PSScriptRoot $ExpectedRevision
 Write-Host 'HOST ENVIRONMENT PASS'
 Assert-BridgeHostAccount $PSScriptRoot
 Write-Host 'HOST ACCOUNT PASS (READ ONLY)'
 $raw=Invoke-BridgeHostGh $PSScriptRoot 'api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/develop/1.10.0'
 $r=ConvertFrom-Json -InputObject $raw
 if($r.ref -cne 'refs/heads/develop/1.10.0' -or $r.object.type -cne 'commit' -or $r.object.sha -cnotmatch '\A[a-f0-9]{40}\z'){throw 'REMOTE_REF_INVALID'}
 Write-Host ('REMOTE BASE: '+$r.object.sha)
 Write-Host 'HOST READINESS PASS (READ ONLY)'
}
