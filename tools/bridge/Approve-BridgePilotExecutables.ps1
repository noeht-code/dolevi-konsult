param([Parameter(Mandatory=$true)][string]$CodexVersion,[Parameter(Mandatory=$true)][string]$ExpectedRevision,[switch]$Rotate)
$ErrorActionPreference='Stop'
throw 'EXECUTABLE_APPROVAL_DISABLED_PENDING_C52_REVIEW'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
. (Join-Path $PSScriptRoot 'BridgeExecutableRotation.ps1')
Assert-BridgePilotEnvironment $PSScriptRoot $CodexVersion
$root=Join-Path $env:LOCALAPPDATA 'DoleviBridge'
$g=Enter-BridgeGuard $root
try{
 $approvalPath=Join-Path $root 'executables.json'
 if((Test-Path -LiteralPath (Join-Path $root 'executables-rotation-intent.json')) -or @(Get-ChildItem -LiteralPath $root -Filter 'executables-next-*.json' -Force).Count -gt 0){throw 'UNRECONCILED_EXECUTABLE_ROTATION'}
 $exists=Test-Path -LiteralPath $approvalPath
 if($exists -ne [bool]$Rotate){throw 'EXPLICIT_ROTATION_REQUIRED'}
 $oldHash=''
 if($Rotate){
  $old=Read-BridgeGuardRecord $approvalPath
  $oldHash=(Get-FileHash -LiteralPath $approvalPath -Algorithm SHA256).Hash
  Write-Host 'Previous approval:'
  Write-Host ($old|ConvertTo-Json -Depth 5 -Compress)
 }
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
  if($Rotate){Update-BridgeExecutableApproval $root $ids $decision $oldHash}
  else{Save-BridgeExecutableApproval $root $ids $decision}
  Set-BridgeExecutableBindings (Read-BridgeExecutableApproval $root)
  Write-Host 'EXECUTABLE APPROVAL CONFIRMED'
 }
}finally{Exit-BridgeGuard $g}
