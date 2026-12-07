$ErrorActionPreference='Stop'
$generator=Join-Path $PSScriptRoot 'New-BridgeExternalManifest.ps1'
$git=(Get-Command git.exe -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source
$gitHash=(Get-FileHash -LiteralPath $git -Algorithm SHA256).Hash
$temp=Join-Path ([IO.Path]::GetTempPath()) ('issuance-test-'+[guid]::NewGuid().ToString('N'))
$root=Join-Path $temp 'repo'
$dir=Join-Path $root 'tools\bridge'
$count=0
function Check([bool]$Condition,[string]$Name){
 if(-not $Condition){throw "FAILED: $Name"}
 $script:count++
 Write-Host "PASS: $Name"
}
function Git([string[]]$Arguments){
 $result=& $git -C $root -c core.hooksPath=NUL -c core.autocrlf=false @Arguments
 if($LASTEXITCODE -ne 0){throw 'TEST_GIT_FAILED'}
 return $result
}
function Issue([string]$Revision,[string]$Output,[string]$Hash=$gitHash){
 & $generator -RepositoryRoot $root -Revision $Revision -GitPath $git -GitSha256 $Hash -OutputPath $Output
}
function Reject([string]$Revision,[string]$Output,[string]$Reason,[string]$Hash=$gitHash){
 try{Issue $Revision $Output $Hash;return $false}
 catch{return ($_.Exception.Message -ceq $Reason)}
}
try{
 New-Item -ItemType Directory -Path $dir -Force|Out-Null
 Git @('init','--template=','-q')|Out-Null
 Git @('config','user.name','Bridge Test')|Out-Null
 Git @('config','user.email','bridge@example.invalid')|Out-Null
 $file=Join-Path $dir 'fixture.ps1'
 [IO.File]::WriteAllBytes($file,[byte[]]@(65,10,66,10))
 $digest=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
 Git @('add','--','tools/bridge/fixture.ps1')|Out-Null
 Git @('commit','-qm','fixture')|Out-Null
 $revision=Git @('rev-parse','HEAD')
 $one=Join-Path $temp 'one.txt'
 $two=Join-Path $temp 'two.txt'
 Issue $revision $one
 $expected=$digest+'  tools/bridge/fixture.ps1'+[char]10
 Check ([IO.File]::ReadAllText($one) -ceq $expected) 'Exact committed bytes and LF serialization'
 [IO.File]::WriteAllBytes($file,[byte[]]@(65,13,10,66,13,10))
 Issue $revision $two
 Check ((Get-FileHash -LiteralPath $one).Hash -ceq (Get-FileHash -LiteralPath $two).Hash) 'CRLF checkout does not affect issuance'
 [IO.File]::WriteAllText($file,'changed')
 $three=Join-Path $temp 'three.txt'
 Issue $revision $three
 Check ([IO.File]::ReadAllText($three) -ceq $expected) 'Dirty checkout does not affect issuance'
 $rejected=$false
 try{Issue $revision $one}catch{$rejected=$true}
 Check ($rejected -and [IO.File]::ReadAllText($one) -ceq $expected) 'Existing manifest preserved'
 Check (Reject $revision (Join-Path $root 'manifest.txt') 'ISSUANCE_INTERNAL_OUTPUT') 'Internal output rejected'
 Check (Reject $revision (Join-Path $temp 'bad.txt') 'ISSUANCE_GIT_HASH' ('0'*64)) 'Wrong Git hash rejected'
 $blob=Git @('rev-parse','HEAD:tools/bridge/fixture.ps1')
 Check (Reject $blob (Join-Path $temp 'blob.txt') 'ISSUANCE_NOT_COMMIT') 'Blob revision rejected'
 Git @('update-index','--chmod=+x','tools/bridge/fixture.ps1')|Out-Null
 Git @('commit','-qm','executable')|Out-Null
 $executable=Git @('rev-parse','HEAD')
 Check (Reject $executable (Join-Path $temp 'exec.txt') 'ISSUANCE_TREE_ENTRY') 'Executable tree entry rejected'
 Check (Reject $revision (Join-Path $temp 'invalid.json') 'ISSUANCE_OUTPUT_NAME') 'Unsupported output extension rejected'
 Check (Reject $revision (Join-Path $temp 'NUL.txt') 'ISSUANCE_OUTPUT_NAME') 'Reserved output name rejected'
 [IO.File]::WriteAllBytes($file,[byte[]]@(65,10,66,10))
 Git @('add','--','tools/bridge/fixture.ps1')|Out-Null
 Git @('update-index','--chmod=-x','tools/bridge/fixture.ps1')|Out-Null
 $other=Join-Path $dir 'aaa.ps1'
 [IO.File]::WriteAllText($other,'second')
 $otherHash=(Get-FileHash -LiteralPath $other -Algorithm SHA256).Hash.ToLowerInvariant()
 Git @('add','--','tools/bridge/aaa.ps1')|Out-Null
 Git @('commit','-qm','multiple files')|Out-Null
 $multiple=Git @('rev-parse','HEAD')
 $sorted=Join-Path $temp 'sorted.txt'
 Issue $multiple $sorted
 $expectedSorted=$otherHash+'  tools/bridge/aaa.ps1'+[char]10+$expected
 Check ([IO.File]::ReadAllText($sorted) -ceq $expectedSorted) 'Ordinal path sorting and exact committed bytes'
 Write-Host "MANIFEST ISSUANCE TESTS PASS: $count"
}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}
