. (Join-Path $PSScriptRoot 'BridgeGitMetadata.ps1')
. (Join-Path $PSScriptRoot 'BridgeExecutableIdentity.ps1')
# Host bindings for attended pilot; no automatic entry point or polling.
. (Join-Path $PSScriptRoot 'BridgeWorker.ps1')
function Invoke-BridgeHostGh([string]$Directory,[string]$Arguments,[string]$InputText=''){
 $gh=Get-BridgeBoundExecutable 'gh.exe'
 $r=Invoke-BridgeSupervisedProcess $gh $Arguments $Directory $InputText 90
 if($r.status -cne 'EXITED' -or $r.exitCode -ne 0 -or $r.termination -cne 'NOT_REQUIRED'){throw 'GH_OPERATION_UNCONFIRMED'}
 return $r.stdout
}
# Read-only authenticated identity check. Never print tokens or raw account responses.
function Assert-BridgeHostAccount([string]$Directory){
 $raw=Invoke-BridgeHostGh $Directory 'api --hostname github.com --method GET user'
 if($raw -isnot [string] -or $raw.Length -gt 32768){throw 'GH_ACCOUNT_RESPONSE'}
 $account=ConvertFrom-Json -InputObject $raw -ErrorAction Stop
 if($account -isnot [pscustomobject] -or $account.login -isnot [string] -or $account.login -cne 'noeht-code' -or $account.type -cne 'User'){throw 'GH_ACCOUNT_MISMATCH'}
}
function New-BridgeHostWorkspace([string]$Parent,[string]$Name,[string]$Base){
 Assert-BridgeGuardDirectory $Parent
 if($Name -cnotmatch '\A(agent|publication)-[a-f0-9]{32}\z' -or $Base -cnotmatch '\A[a-f0-9]{40}\z'){throw 'WORKSPACE_ID'}
 $path=Join-Path $Parent $Name
 if(Test-Path -LiteralPath $path){throw 'WORKSPACE_EXISTS'}
 [void][IO.Directory]::CreateDirectory($path)
 Invoke-BridgePublicationGit $path 'clone --template= --no-tags --single-branch --branch develop/1.10.0 https://github.com/noeht-code/dolevi-konsult.git .'|Out-Null
 Assert-BridgeHostWorkspaceConfig $path
 if((Invoke-BridgePublicationGit $path 'rev-parse HEAD') -cne $Base){throw 'WORKSPACE_BASE'}
 if((Invoke-BridgePublicationGit $path 'remote get-url origin') -cne 'https://github.com/noeht-code/dolevi-konsult.git'){throw 'WORKSPACE_REMOTE'}
 if((Invoke-BridgePublicationGit $path 'status --porcelain --untracked-files=all --ignored') -cne ''){throw 'WORKSPACE_DIRTY'}
 if($Name.StartsWith('agent-')){Invoke-BridgePublicationGit $path 'remote remove origin'|Out-Null}
 Assert-BridgeHostWorkspaceConfig $path
 if($Name.StartsWith('agent-') -and (Invoke-BridgePublicationGit $path 'remote') -cne ''){throw 'AGENT_REMOTE_PRESENT'}
 return $path
}
function Assert-BridgeHostPublicationIdentity([string]$Branch,[string]$Head){
 if($Branch -cnotmatch '\Abridge/v060-pilot-[1-9][0-9]*-[a-f0-9]{32}\z' -or $Head -cnotmatch '\A[a-f0-9]{40}\z'){throw 'PUBLICATION_ID'}
}
function Push-BridgeHostCommit([string]$Directory,[string]$Branch,[string]$Head,[string]$Base){
 Assert-BridgeHostPublicationIdentity $Branch $Head
 Assert-BridgeHostWorkspaceConfig $Directory
 if((Invoke-BridgePublicationGit $Directory 'rev-parse HEAD') -cne $Head){throw 'HEAD_CHANGED'}
 # Verify the exact fixture commit again immediately before transport.
 $parent=$Base
 Assert-BridgeHostFixtureCommit $Directory $Head $parent
 $baseRef=ConvertFrom-Json -InputObject (Invoke-BridgeHostGh $Directory 'api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/develop/1.10.0') -ErrorAction Stop
 Assert-BridgePublishedRef $baseRef 'develop/1.10.0' $parent
 $existing=Invoke-BridgePublicationGit $Directory "ls-remote --refs https://github.com/noeht-code/dolevi-konsult.git refs/heads/$Branch"
 if($existing -isnot [string] -or $existing -cne ''){throw 'REMOTE_BRANCH_ALREADY_EXISTS'}
 # Empty lease requires branch absence; never overwrite existing remote branch.
 Assert-BridgeHostWorkspaceConfig $Directory
 $auth=Get-BridgePushAuthArguments
 Assert-BridgeHostAccount $Directory
 Invoke-BridgePublicationGit $Directory "$auth push --force-with-lease=refs/heads/$($Branch): https://github.com/noeht-code/dolevi-konsult.git $($Head):refs/heads/$Branch"|Out-Null
 $raw=Invoke-BridgeHostGh $Directory "api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/$Branch"
 $receipt=ConvertFrom-Json -InputObject $raw -ErrorAction Stop
 Assert-BridgePublishedRef $receipt $Branch $Head
 return $receipt
}
function New-BridgeHostDraftPR([string]$Directory,[string]$Branch,[string]$Head,[string]$Base){
 Assert-BridgeHostPublicationIdentity $Branch $Head
 if($Base -cnotmatch '\A[a-f0-9]{40}\z'){throw 'PUBLICATION_BASE_ID'}
 $baseRef=ConvertFrom-Json -InputObject (Invoke-BridgeHostGh $Directory 'api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/develop/1.10.0') -ErrorAction Stop
 Assert-BridgePublishedRef $baseRef 'develop/1.10.0' $Base
 $headRef=ConvertFrom-Json -InputObject (Invoke-BridgeHostGh $Directory "api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/$Branch") -ErrorAction Stop
 Assert-BridgePublishedRef $headRef $Branch $Head
 $body=@{title='Bridge v0.6 fixture pilot';body='Disposable fixture pilot. Do not merge.';head=$Branch;base='develop/1.10.0';draft=$true}|ConvertTo-Json -Compress
 Assert-BridgeHostAccount $Directory
 $raw=Invoke-BridgeHostGh $Directory 'api --method POST repos/noeht-code/dolevi-konsult/pulls --input -' $body
 $created=ConvertFrom-Json -InputObject $raw -ErrorAction Stop
 Assert-BridgePublishedPR $created $Branch $Head $Base
 $number=[int]$created.number
 $raw=Invoke-BridgeHostGh $Directory "api --method GET repos/noeht-code/dolevi-konsult/pulls/$number"
 $readback=ConvertFrom-Json -InputObject $raw -ErrorAction Stop
 Assert-BridgePublishedPR $readback $Branch $Head $Base
 if($readback.number -ne $number){throw 'REMOTE_PR_NUMBER_MISMATCH'}
 return $readback
}
function Send-BridgeHostReport([string]$Directory,$Summary){
 $issue=[int]$Summary.issue
 if($issue -le 0){throw 'REPORT_ISSUE'}
 $body=Get-BridgeReportBody $Summary
 $inputJson=@{body=$body}|ConvertTo-Json -Compress
 Assert-BridgeHostAccount $Directory
 $raw=Invoke-BridgeHostGh $Directory "api --method POST repos/noeht-code/dolevi-konsult/issues/$issue/comments --input -" $inputJson
 $receipt=ConvertFrom-Json -InputObject $raw -ErrorAction Stop
 if(($receipt.id -isnot [int] -and $receipt.id -isnot [long]) -or $receipt.user.login -cne 'noeht-code' -or $receipt.id -le 0 -or $receipt.body -cne $body -or $receipt.issue_url -cne "https://api.github.com/repos/noeht-code/dolevi-konsult/issues/$issue"){throw 'REPORT_RECEIPT'}
 $commentId=[long]$receipt.id
 $readback=ConvertFrom-Json -InputObject (Invoke-BridgeHostGh $Directory "api --method GET repos/noeht-code/dolevi-konsult/issues/comments/$commentId") -ErrorAction Stop
 if(($readback.id -isnot [int] -and $readback.id -isnot [long]) -or $readback.user.login -cne 'noeht-code' -or $readback.id -ne $commentId -or $readback.body -cne $body -or $readback.issue_url -cne $receipt.issue_url){throw 'REPORT_READBACK'}
 return @{schema='dolevi-report-receipt-1';runId=$Summary.runId;issue=$issue;author='noeht-code';commentId=$commentId;bodySha256=(Get-BridgeReportDigest $Summary)}
}

function Get-BridgePushAuthArguments {
 if($null -eq $script:BridgeExecutableBindings){throw 'PUSH_BINDING_REQUIRED'}
 $gh=Get-BridgeBoundExecutable 'gh.exe'
 # Git invokes shell helpers; restrict path characters and quote the absolute path.
 if($gh -notmatch '\A[A-Za-z]:\\[A-Za-z0-9 ._()\\-]+\\gh\.exe\z'){throw 'GH_HELPER_PATH'}
 $shellPath=$gh.Replace('\','/')
 return ('-c credential.helper= -c "credential.https://github.com.helper=!'+[char]39+$shellPath+[char]39+' auth git-credential" -c credential.interactive=false')
}
function Assert-BridgeHostIndexFlags([string]$Directory){
 $entries=Invoke-BridgePublicationGit $Directory 'ls-files -v'
 if($entries -isnot [string]){throw 'WORKSPACE_INDEX_FORMAT'}
 if($entries -ceq ''){return}
 foreach($entry in ($entries -split '\r?\n')){
  if($entry -cnotmatch '\AH .+\z'){throw 'WORKSPACE_INDEX_FLAGS'}
 }
}

function Assert-BridgeHostWorkspaceConfig([string]$Directory){
 Assert-BridgeGitMetadata $Directory
 Assert-BridgeGuardDirectory $Directory
 Assert-BridgeGuardDirectory (Join-Path $Directory '.git')
 $config=Get-Item -LiteralPath (Join-Path $Directory '.git\config') -Force -ErrorAction Stop
 if($config.PSIsContainer -or ($config.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'WORKSPACE_CONFIG_FILE'}
 $keys=Invoke-BridgePublicationGit $Directory 'config --local --no-includes --name-only --list'
 foreach($key in ($keys -split '\r?\n')){
  if($key -cnotmatch '\A(core\.(repositoryformatversion|filemode|bare|logallrefupdates|symlinks|ignorecase)|remote\.origin\.(url|fetch|tagopt)|branch\.develop/1\.10\.0\.(remote|merge))\z'){throw ('WORKSPACE_CONFIG_KEY: '+$key)}
 }
 $seen=@{}
 foreach($key in ($keys -split '\r?\n')){
  if($seen.ContainsKey($key)){throw 'WORKSPACE_CONFIG_DUPLICATE'}
  $seen[$key]=$true
  $value=Invoke-BridgePublicationGit $Directory "config --local --no-includes --get $key"
  switch -CaseSensitive ($key){
   'core.repositoryformatversion' {if($value -cne '0'){throw 'WORKSPACE_CONFIG_VALUE'}}
   'core.bare' {if($value -cne 'false'){throw 'WORKSPACE_CONFIG_VALUE'}}
   'remote.origin.url' {if($value -cne 'https://github.com/noeht-code/dolevi-konsult.git'){throw 'WORKSPACE_CONFIG_VALUE'}}
   'remote.origin.tagopt' {if($value -cne '--no-tags'){throw 'WORKSPACE_CONFIG_VALUE: remote.origin.tagopt'}}
   'remote.origin.fetch' {if($value -cne '+refs/heads/develop/1.10.0:refs/remotes/origin/develop/1.10.0'){throw 'WORKSPACE_CONFIG_VALUE'}}
   'branch.develop/1.10.0.remote' {if($value -cne 'origin'){throw 'WORKSPACE_CONFIG_VALUE'}}
   'branch.develop/1.10.0.merge' {if($value -cne 'refs/heads/develop/1.10.0'){throw 'WORKSPACE_CONFIG_VALUE'}}
   default {if($value -cnotin @('true','false')){throw 'WORKSPACE_CONFIG_VALUE'}}
  }
 }
 if(-not $seen.ContainsKey('core.bare') -or -not $seen.ContainsKey('core.repositoryformatversion')){throw 'WORKSPACE_CONFIG_REQUIRED'}
 Assert-BridgeHostIndexFlags $Directory
}

function Assert-BridgeHostFixtureCommit([string]$Directory,[string]$Head,[string]$Base){
 if($Head -cnotmatch '\A[a-f0-9]{40}\z' -or $Base -cnotmatch '\A[a-f0-9]{40}\z'){throw 'HOST_FIXTURE_ID'}
 Assert-BridgeHostWorkspaceConfig $Directory
 if((Invoke-BridgePublicationGit $Directory 'rev-parse HEAD') -cne $Head -or (Invoke-BridgePublicationGit $Directory 'rev-list --parents -n 1 HEAD') -cne "$Head $Base"){throw 'HOST_FIXTURE_PARENT'}
 if((Invoke-BridgePublicationGit $Directory "diff-tree --no-commit-id --name-status -r $Base $Head") -cne ('A'+[char]9+'bridge-pr-smoke.txt')){throw 'HOST_FIXTURE_DIFF'}
 $tree=Invoke-BridgePublicationGit $Directory 'ls-tree HEAD -- bridge-pr-smoke.txt'
 $allowed=@()
 $sha=[Security.Cryptography.SHA1]::Create()
 try{
  $expected='DOLEVI BRIDGE PR TEST'
  foreach($content in @($expected,($expected+[char]10),($expected+[char]13+[char]10))){
   $bytes=[Text.Encoding]::ASCII.GetBytes($content)
   $header=[Text.Encoding]::ASCII.GetBytes(('blob '+$bytes.Length+[char]0))
   $hash=[BitConverter]::ToString($sha.ComputeHash([byte[]]($header+$bytes))).Replace('-','').ToLowerInvariant()
   $allowed+=('100644 blob '+$hash+[char]9+'bridge-pr-smoke.txt')
  }
 }finally{$sha.Dispose()}
 if($tree -cnotin $allowed){throw 'HOST_FIXTURE_BLOB'}
 if((Invoke-BridgePublicationGit $Directory 'status --porcelain --untracked-files=all --ignored') -cne ''){throw 'HOST_FIXTURE_DIRTY'}
}
