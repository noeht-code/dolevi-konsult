$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-isolation-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($root)
$old=$env:GIT_CONFIG_GLOBAL
$oldSystem=$env:GIT_CONFIG_NOSYSTEM
try{
 $config=Join-Path $root 'global.gitconfig'
 [IO.File]::WriteAllText($config,"[filter "+[char]34+"lfs"+[char]34+"]"+[Environment]::NewLine+" clean = synthetic-command")
 $env:GIT_CONFIG_GLOBAL=$config
 $env:GIT_CONFIG_NOSYSTEM='1'
 Check (Reject {Assert-BridgeIsolatedGitConfig $root}) 'Ambient filter rejected'
 Invoke-BridgeIsolatedGitEnvironment {
  Check ($env:GIT_CONFIG_GLOBAL -ceq 'NUL' -and $env:GIT_CONFIG_NOSYSTEM -ceq '1') 'Scoped configuration active'
  Assert-BridgeIsolatedGitConfig $root
  Check $true 'Ambient filter excluded'
  Invoke-BridgePublicationGit $root 'init --template= -q'|Out-Null
  Invoke-BridgePublicationGit $root '-c user.name=Bridge -c user.email=bridge@example.invalid -c commit.gpgsign=false commit --allow-empty -qm baseline'|Out-Null
  $base=Invoke-BridgePublicationGit $root 'rev-parse HEAD'
  # Synthetic global config is outside the trusted tree after moving into a child repo.
  Remove-Item -LiteralPath $config
  Check (Reject {Assert-BridgeTrustedRevision $root $base}) 'Empty trusted tree rejected'
  $bridge=Join-Path $root 'tools\bridge'
  [void][IO.Directory]::CreateDirectory($bridge)
  $file=Join-Path $bridge 'fixture.ps1'
  [IO.File]::WriteAllText($file,('fixture'+[char]10))
  Invoke-BridgePublicationGit $root 'add -- tools/bridge/fixture.ps1'|Out-Null
  Invoke-BridgePublicationGit $root '-c user.name=Bridge -c user.email=bridge@example.invalid -c commit.gpgsign=false commit -qm fixture'|Out-Null
  $base=Invoke-BridgePublicationGit $root 'rev-parse HEAD'
  Assert-BridgeTrustedBlobs $root $base
  Check $true 'Exact raw blob accepted'
  [IO.File]::WriteAllText($file,('fixture'+[char]13+[char]10))
  Check (Reject {Assert-BridgeTrustedBlobs $root $base}) 'CRLF raw mismatch rejected'
  [IO.File]::WriteAllText($file,('fixture'+[char]10))
  Remove-Item -LiteralPath $file
  Check (Reject {Assert-BridgeTrustedBlobs $root $base}) 'Missing raw blob rejected'
  [IO.File]::WriteAllText($file,('fixture'+[char]10))
  Assert-BridgeTrustedRevision $root $base

  Check (Reject {Assert-BridgeTrustedRevision $root ('0'*40)}) 'Wrong revision rejected'
  [IO.File]::WriteAllText((Join-Path $root 'extra.txt'),'synthetic')
  Check (Reject {Assert-BridgeTrustedRevision $root $base}) 'Dirty revision rejected'
  Assert-BridgeHostWorkspaceConfig $root
  Check $true 'Clean workspace config accepted'
  Invoke-BridgePublicationGit $root 'update-index --assume-unchanged -- tools/bridge/fixture.ps1'|Out-Null
  Check (Reject {Assert-BridgeHostWorkspaceConfig $root}) 'Assume unchanged rejected'
  Invoke-BridgePublicationGit $root 'update-index --no-assume-unchanged -- tools/bridge/fixture.ps1'|Out-Null
  Invoke-BridgePublicationGit $root 'update-index --skip-worktree -- tools/bridge/fixture.ps1'|Out-Null
  Check (Reject {Assert-BridgeHostWorkspaceConfig $root}) 'Skip worktree rejected'
  Invoke-BridgePublicationGit $root 'update-index --no-skip-worktree -- tools/bridge/fixture.ps1'|Out-Null
  Assert-BridgeHostWorkspaceConfig $root
  Check $true 'Restored index flags accepted'

  Invoke-BridgePublicationGit $root 'config remote.origin.url https://example.invalid/repo.git'|Out-Null
  Check (Reject {Assert-BridgeHostWorkspaceConfig $root}) 'Wrong remote value rejected'
  Invoke-BridgePublicationGit $root 'config --unset remote.origin.url'|Out-Null
  Invoke-BridgePublicationGit $root 'config --add core.bare false'|Out-Null
  Check (Reject {Assert-BridgeHostWorkspaceConfig $root}) 'Duplicate config rejected'
  Invoke-BridgePublicationGit $root 'config --replace-all core.bare false'|Out-Null
  Check (Reject {Get-BridgePushAuthArguments}) 'Unbound push authentication rejected'
  Invoke-BridgePublicationGit $root 'config credential.helper synthetic-command'|Out-Null
  Check (Reject {Assert-BridgeIsolatedGitConfig $root}) 'Local credential helper rejected'
  Check (Reject {Assert-BridgeHostWorkspaceConfig $root}) 'Workspace credential helper rejected'
 }
 Check ($env:GIT_CONFIG_GLOBAL -ceq $config) 'Environment restored after success'
 Check (Reject {Invoke-BridgeIsolatedGitEnvironment {throw 'synthetic'}}) 'Exception propagated'
 Check ($env:GIT_CONFIG_GLOBAL -ceq $config) 'Environment restored after exception'
 Write-Host 'PILOT ISOLATION TESTS PASS: 21'
}finally{
 $env:GIT_CONFIG_GLOBAL=$old
 $env:GIT_CONFIG_NOSYSTEM=$oldSystem
 Remove-Item -LiteralPath $root -Recurse -Force
}
