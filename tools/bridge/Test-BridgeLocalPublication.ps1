$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-local-push-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
try{
 Invoke-BridgeIsolatedGitEnvironment {
  $src=Join-Path $root 'source'
  $remote=Join-Path $root 'remote.git'
  [void][IO.Directory]::CreateDirectory($src)
  [void][IO.Directory]::CreateDirectory($remote)
  Invoke-BridgePublicationGit $src 'init --template= -q'|Out-Null
  Invoke-BridgePublicationGit $remote 'init --bare --template= -q'|Out-Null
  Invoke-BridgePublicationGit $src '-c user.name=Bridge -c user.email=bridge@example.invalid -c commit.gpgsign=false commit --allow-empty -qm baseline'|Out-Null
  $head=Invoke-BridgePublicationGit $src 'rev-parse HEAD'
  $ref='refs/heads/bridge-local-test'
  Invoke-BridgePublicationGit $src "push --force-with-lease=$($ref): `"$remote`" $($head):$ref"|Out-Null
  Check ((Invoke-BridgePublicationGit $remote "rev-parse $ref") -ceq $head) 'Create-only local push'
  Invoke-BridgePublicationGit $src '-c user.name=Bridge -c user.email=bridge@example.invalid -c commit.gpgsign=false commit --allow-empty -qm second'|Out-Null
  $next=Invoke-BridgePublicationGit $src 'rev-parse HEAD'
  $rejected=$false
  try{Invoke-BridgePublicationGit $src "push --force-with-lease=$($ref): `"$remote`" $($next):$ref"|Out-Null}catch{$rejected=$true}
  Check $rejected 'Existing branch overwrite rejected'
  Check ((Invoke-BridgePublicationGit $remote "rev-parse $ref") -ceq $head) 'Original remote ref unchanged'
 }
 Write-Host 'LOCAL PUBLICATION TESTS PASS: 3'
}finally{Remove-Item -LiteralPath $root -Recurse -Force}
