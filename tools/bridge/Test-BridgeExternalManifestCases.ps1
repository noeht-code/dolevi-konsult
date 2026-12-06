$ErrorActionPreference='Stop'
$verifier=Join-Path $PSScriptRoot 'Test-BridgeExternalManifest.ps1'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('manifest-test-'+[guid]::NewGuid().ToString('N'))
$root=Join-Path $temp 'repo'
$dir=Join-Path $root 'tools\bridge'
$manifest=Join-Path $temp 'manifest.txt'
$file=Join-Path $dir 'fixture.ps1'
$count=0
function Check([bool]$Condition,[string]$Name){
 if(-not $Condition){throw "FAILED: $Name"}
 $script:count++
 Write-Host "PASS: $Name"
}
function Reject([string]$Hash,[string]$Reason,[string]$Path=$manifest){
 try{& $verifier -RepositoryRoot $root -ManifestPath $Path -ExpectedManifestSha256 $Hash;return $false}
 catch{return ($_.Exception.Message -ceq $Reason)}
}
try{
 New-Item -ItemType Directory -Path $dir -Force|Out-Null
 [IO.File]::WriteAllText($file,'fixture')
 $line=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash+'  tools/bridge/fixture.ps1'
 [IO.File]::WriteAllText($manifest,$line)
 $hash=(Get-FileHash -LiteralPath $manifest -Algorithm SHA256).Hash
 & $verifier -RepositoryRoot $root -ManifestPath $manifest -ExpectedManifestSha256 $hash
 Check $true 'Valid manifest'
 Check (Reject ('0'*64) 'MANIFEST_HASH_MISMATCH') 'Wrong manifest hash'
 [IO.File]::WriteAllText($file,'changed')
 Check (Reject $hash 'MANIFEST_SOURCE_MISMATCH') 'Changed source'
 [IO.File]::WriteAllText($file,'fixture')
 Remove-Item -LiteralPath $file
 Check (Reject $hash 'MANIFEST_MISSING_FILE') 'Missing source'
 [IO.File]::WriteAllText($file,'fixture')
 $extra=Join-Path $dir 'extra.ps1'
 [IO.File]::WriteAllText($extra,'extra')
 Check (Reject $hash 'MANIFEST_EXTRA_FILE') 'Unexpected source'
 Remove-Item -LiteralPath $extra
 [IO.File]::WriteAllText($manifest,($line+[Environment]::NewLine+$line))
 Check (Reject (Get-FileHash -LiteralPath $manifest).Hash 'MANIFEST_PATH') 'Duplicate entry'
 [IO.File]::WriteAllText($manifest,$line.Replace('fixture.ps1','../fixture.ps1'))
 Check (Reject (Get-FileHash -LiteralPath $manifest).Hash 'MANIFEST_PATH') 'Traversal entry'
 [IO.File]::WriteAllText($manifest,'')
 Check (Reject (Get-FileHash -LiteralPath $manifest).Hash 'MANIFEST_EMPTY') 'Empty manifest'
 [IO.File]::WriteAllText($manifest,$line)
 $inside=Join-Path $root 'manifest.txt'
 [IO.File]::WriteAllText($inside,$line)
 Check (Reject $hash 'MANIFEST_INSIDE_REPOSITORY' $inside) 'Internal manifest rejected'
 Remove-Item -LiteralPath $inside
 & $verifier -RepositoryRoot $root -ManifestPath $manifest -ExpectedManifestSha256 $hash
 Check $true 'Restored fixture accepted'
 Write-Host "EXTERNAL MANIFEST TESTS PASS: $count"
}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}
