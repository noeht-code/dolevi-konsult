$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-meta-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory((Join-Path $root '.git\objects\info'))
try{
 Assert-BridgeGitMetadata $root
 Check $true 'Clean synthetic metadata accepted'
 foreach($relative in @('objects\info\alternates','objects\info\http-alternates','info\attributes','info\grafts','config.worktree','commondir','shallow','refs\replace','hooks\pre-commit','index.lock')){
  $p=Join-Path (Join-Path $root '.git') $relative
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($p))
  [IO.File]::WriteAllText($p,'synthetic')
  Check (Reject {Assert-BridgeGitMetadata $root}) ('Forbidden metadata: '+$relative)
  Remove-Item -LiteralPath $p -Force
 }
 Assert-BridgeGitMetadata $root
 Check $true 'Clean metadata accepted after removal'
 $packed=Join-Path $root '.git\packed-refs'
 [IO.File]::WriteAllText($packed,('a'*40)+' refs/heads/main'+[char]10)
 Assert-BridgeGitMetadata $root
 Check $true 'Ordinary packed ref accepted'
 [IO.File]::AppendAllText($packed,('b'*40)+' refs/replace/'+('c'*40)+[char]10)
 Check (Reject {Assert-BridgeGitMetadata $root}) 'Packed replacement rejected'
 Remove-Item -LiteralPath $packed
 Write-Host 'GIT METADATA TESTS PASS: 14'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
