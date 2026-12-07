param([Parameter(Mandatory=$true)][string]$ExpectedRevision,[Parameter(Mandatory=$true)][string]$CodexVersion)
$ErrorActionPreference='Stop'
$tests=@('Test-BridgeCorrectionChecks.ps1','Test-BridgeCorrectionState.ps1','Test-BridgeFixtureInspection.ps1','Test-BridgeObservedEvidence.ps1','Test-BridgeLocalApproval.ps1','Test-BridgeSimulatedLoop.ps1','Test-BridgeCodexAdapter.ps1','Test-BridgeCorrectionCore.ps1','Test-BridgeProcessSupervisor.ps1','Test-BridgeJobObject.ps1','Test-BridgeLifecycleGuard.ps1','Test-BridgeGuardHardening.ps1','Test-BridgeTaskValidator.ps1','Test-BridgeAuthorizationPackage.ps1','Test-BridgeWorkerPackage.ps1','Test-BridgePilotPreflight.ps1','Test-BridgePilotIsolation.ps1','Test-BridgeExecutableIdentity.ps1','Test-BridgeWorkspaceCleanup.ps1','Test-BridgeLocalPublication.ps1','Test-BridgeExecutableRotation.ps1','Test-BridgeGitMetadata.ps1','Test-BridgeHostPublication.ps1','Test-BridgeExternalManifestCases.ps1','Test-BridgeManifestIssuance.ps1','Test-BridgeReportReceipt.ps1','Test-BridgePhaseTransitions.ps1','Test-BridgeBootstrap.ps1')
foreach($file in @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File)){
 $tokens=$null;$errors=$null
 [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
 if($errors.Count -gt 0){$errors|Format-List;throw "Syntax failed: $($file.Name)"}
 Write-Host "SYNTAX PASS: $($file.Name)"
}
foreach($test in $tests){
 Write-Host "=== $test ==="
 & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $test)
 if($LASTEXITCODE -ne 0){throw "Test failed: $test"}
}
Write-Host 'FULL C5.1 COMPONENT REGRESSION PASS'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'Test-BridgePilotHostReadiness.ps1') -ExpectedRevision $ExpectedRevision -CodexVersion $CodexVersion
if($LASTEXITCODE -ne 0){throw 'HOST READINESS NOT CONFIRMED'}
Write-Host 'FULL C5.1 READINESS PASS'
