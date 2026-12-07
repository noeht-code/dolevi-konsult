$ErrorActionPreference='Stop'
$root=Join-Path ([IO.Path]::GetTempPath()) ('bootstrap-'+[guid]::NewGuid().ToString('N'))
$count=0
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action,[string]$reason){try{& $action|Out-Null;return $false}catch{if($_.Exception.Message -cne $reason){throw};return $true}}
try{
 $repo=Join-Path $root 'repo'
 $bridge=Join-Path $repo 'tools\bridge'
 [void][IO.Directory]::CreateDirectory($bridge)
 $launcher=Join-Path $root 'Start-BridgeVerifiedReadiness.ps1'
 $verifier=Join-Path $root 'Test-BridgeExternalManifest.ps1'
 $manifest=Join-Path $root 'manifest.txt'
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Start-BridgeVerifiedReadiness.ps1') -Destination $launcher
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Test-BridgeExternalManifest.ps1') -Destination $verifier
 $entry=Join-Path $bridge 'Test-BridgePilotHostReadiness.ps1'
 $marker=Join-Path $root 'loaded.txt'
 $source='param($ExpectedRevision,$CodexVersion); [IO.File]::WriteAllText((Join-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot))) "loaded.txt"),"READY")'
 [IO.File]::WriteAllText($entry,$source,[Text.Encoding]::ASCII)
 $line=(Get-FileHash -LiteralPath $entry -Algorithm SHA256).Hash.ToLowerInvariant()+'  tools/bridge/Test-BridgePilotHostReadiness.ps1'+[char]10
 [IO.File]::WriteAllText($manifest,$line,[Text.Encoding]::ASCII)
 $argsMap=@{RepositoryRoot=$repo;VerifierPath=$verifier;ManifestPath=$manifest;ExpectedVerifierSha256=(Get-FileHash -LiteralPath $verifier).Hash;ExpectedManifestSha256=(Get-FileHash -LiteralPath $manifest).Hash;ExpectedRevision=('a'*40);CodexVersion='0.172.0'}
 $bad=$argsMap.Clone();$bad.ExpectedVerifierSha256='b'*64
 Check (Reject {& $launcher @bad} 'BOOTSTRAP_VERIFIER_HASH') 'Wrong verifier digest rejected'
 $bad=$argsMap.Clone();$bad.ExpectedManifestSha256='b'*64
 Check (Reject {& $launcher @bad} 'MANIFEST_HASH_MISMATCH') 'Wrong manifest digest rejected'
 [IO.File]::AppendAllText($entry,' ')
 Check (Reject {& $launcher @argsMap} 'MANIFEST_SOURCE_MISMATCH') 'Changed source rejected'
 [IO.File]::WriteAllText($entry,$source,[Text.Encoding]::ASCII)
 $extra=Join-Path $bridge 'extra.txt'
 [IO.File]::WriteAllText($extra,'extra')
 Check (Reject {& $launcher @argsMap} 'MANIFEST_EXTRA_FILE') 'Extra source rejected'
 Remove-Item -LiteralPath $extra
 $internal=Join-Path $repo 'verifier.ps1'
 Copy-Item -LiteralPath $verifier -Destination $internal
 $bad=$argsMap.Clone();$bad.VerifierPath=$internal
 Check (Reject {& $launcher @bad} 'BOOTSTRAP_EXTERNAL_REQUIRED') 'Internal verifier rejected'
 Remove-Item -LiteralPath $internal
 Check (-not (Test-Path -LiteralPath $marker)) 'Rejected cases never load readiness code'
 & $launcher @argsMap
 Check (Test-Path -LiteralPath $marker) 'Verified inventory permits synthetic readiness'
 Write-Host "BOOTSTRAP TESTS PASS: $count"
}finally{if(Test-Path -LiteralPath $root){Remove-Item -LiteralPath $root -Recurse -Force}}
