param([Parameter(Mandatory=$true)][string]$CodexVersion,[Parameter(Mandatory=$true)][string]$ExpectedRevision)
$ErrorActionPreference='Stop'
throw 'EXECUTABLE_APPROVAL_DISABLED_PENDING_C52_REVIEW'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
Assert-BridgePilotEnvironment $PSScriptRoot $CodexVersion
$root=Join-Path $env:LOCALAPPDATA 'DoleviBridge'
$g=Enter-BridgeGuard $root
try{
 if(Test-Path -LiteralPath (Join-Path $root 'executables.json')){throw 'EXISTING_EXECUTABLE_APPROVAL'}
 if(Test-Path -LiteralPath $g.state){Assert-BridgePilotHistory $g}
 elseif(Test-Path -LiteralPath (Join-Path $root 'v060-install.json')){throw 'UNRECONCILED_INSTALL'}
 Invoke-BridgeIsolatedGitEnvironment {
  Assert-BridgeIsolatedGitConfig $PSScriptRoot
  Assert-BridgeTrustedRevision $PSScriptRoot $ExpectedRevision
  $ids=$script:BridgeExecutableBindings
  foreach($name in @('git.exe','gh.exe','codex.exe')){
   Write-Host ($ids[$name]|ConvertTo-Json -Compress)
  }
  $decision=Read-Host 'Type JA to approve these exact executable paths and hashes'
  Save-BridgeExecutableApproval $root $ids $decision
  Set-BridgeExecutableBindings (Read-BridgeExecutableApproval $root)
  Write-Host 'EXECUTABLE APPROVAL CONFIRMED'
 }
}finally{Exit-BridgeGuard $g}
