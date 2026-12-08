param([Parameter(Mandatory=$true)][string]$CodexVersion,[Parameter(Mandatory=$true)][string]$ExpectedRevision)
$ErrorActionPreference='Stop'
throw 'INITIALIZATION_DISABLED_PENDING_C51_VERIFICATION'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
Assert-BridgePilotEnvironment $PSScriptRoot $CodexVersion
$root=Join-Path $env:LOCALAPPDATA 'DoleviBridge'
$g=Enter-BridgeGuard $root
try{
 Set-BridgeExecutableBindings (Read-BridgeExecutableApproval $root)
 if((Get-BridgeBoundExecutable 'codex.exe') -cne (Get-BridgePilotCodexPath $CodexVersion)){throw 'CODEX_APPROVAL_VERSION'}
 Invoke-BridgeIsolatedGitEnvironment {
 Assert-BridgeIsolatedGitConfig $PSScriptRoot
 Assert-BridgeTrustedRevision $PSScriptRoot $ExpectedRevision
 Assert-BridgeGuardDirectory (Join-Path $root 'claims')
 if((Test-Path -LiteralPath $g.state) -or (Test-Path -LiteralPath (Join-Path $root 'v060-install.json'))){throw 'EXISTING_STATE'}
 Write-Host "Initialize new v0.6 state at $($g.state). Existing v0.5 claims remain unchanged."
 if((Read-Host 'Type JA to initialize') -cne 'JA'){throw 'INITIALIZATION_DENIED'}
 Initialize-BridgeGuard $g
 Assert-BridgePilotHistory $g
 Write-Host 'PILOT STATE INITIALIZED'
 }
}finally{Exit-BridgeGuard $g}
