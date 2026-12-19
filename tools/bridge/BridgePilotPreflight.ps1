# Read-only checks; no initialization, Codex execution or remote mutation.
. (Join-Path $PSScriptRoot 'BridgeWorkerHost.ps1')
. (Join-Path $PSScriptRoot 'BridgeExecutableIdentity.ps1')
function Assert-BridgePilotHistory($Guard){
 $ErrorActionPreference='Stop'
 Assert-BridgeGuardDirectory $Guard.state
 if(@(Get-ChildItem -LiteralPath (Join-Path $Guard.state 'journal') -Force | Select-Object -First 1601).Count -gt 1600){throw 'PILOT_HISTORY_LIMIT'}
 Assert-BridgeGuardReady $Guard
 $results=@(Get-ChildItem -LiteralPath (Join-Path $Guard.state 'results') -Force)
 $events=@(Get-ChildItem -LiteralPath (Join-Path $Guard.state 'journal') -Force)
 if($results.Count -gt 100 -or $events.Count -gt 1600){throw 'PILOT_HISTORY_LIMIT'}
 $expected=@{}
 foreach($f in $results){
  $r=Read-BridgeGuardRecord $f.FullName
  $id=$r.runId
  $phases=@($events|Where-Object {$_.Name.StartsWith($id+'-')}|Sort-Object Name|ForEach-Object {(Read-BridgeGuardRecord $_.FullName).phase})
  $normal='RUN_CREATED,APPROVAL_CONSUMED,CODEX_STARTED,CODEX_COMPLETED,INDEPENDENT_TEST_PASS,PUBLICATION_STARTED,PUBLICATION_CONFIRMED,CLEANUP_CONFIRMED,REPORT_CONFIRMED,RUN_COMPLETED'
  $corrected='RUN_CREATED,APPROVAL_CONSUMED,CODEX_STARTED,CODEX_COMPLETED,FIXTURE_CONTENT_FAIL,AWAIT_CORRECTION_APPROVAL,CORRECTION_APPROVED,CORRECTION_STARTED,CODEX_COMPLETED,INDEPENDENT_TEST_PASS,PUBLICATION_STARTED,PUBLICATION_CONFIRMED,CLEANUP_CONFIRMED,REPORT_CONFIRMED,RUN_COMPLETED'
  if(($phases -join ',') -cnotin @($normal,$corrected) -or $r.outcome -cne 'PASS'){throw 'PILOT_PHASE_SEQUENCE'}
  $records=@{}
  foreach($prefix in @('publication','pr-intent','publication-receipt','report-intent','report-receipt','workspace')){
   $name=$prefix+'-'+$id+'.json'
   $expected[$name]=$true
   $records[$prefix]=Read-BridgeGuardRecord (Join-Path $Guard.state $name)
   if($records[$prefix].runId -cne $id){throw 'PILOT_RECEIPT_ID'}
  }
  $w=$records.workspace
  if($w.source -isnot [string] -or $w.destination -isnot [string] -or [IO.Path]::GetFileName($w.source) -cnotmatch '\Aagent-[a-f0-9]{32}\z' -or [IO.Path]::GetFileName($w.destination) -cne ([IO.Path]::GetFileName($w.source).Replace('agent-','publication-')) -or [IO.Path]::GetDirectoryName($w.source) -cne [IO.Path]::GetDirectoryName($w.destination) -or (Test-Path -LiteralPath $w.source) -or (Test-Path -LiteralPath $w.destination)){throw 'PILOT_WORKSPACE_HISTORY'}
  $p=$records.publication;$q=$records['pr-intent'];$a=$records['publication-receipt'];$b=$records['report-intent'];$c=$records['report-receipt']
  Assert-BridgeHostPublicationIdentity $p.branch $p.head
  if($p.branch -cne ('bridge/v060-pilot-'+$r.issue+'-'+$id)){throw 'PILOT_BRANCH_BINDING'}
  if($p.base -cne $r.base -or $q.base -cne $r.base -or $b.taskHash -cne $r.taskHash -or $b.issue -ne $r.issue -or $a.pr -le 0 -or $a.draft -isnot [bool] -or -not $a.draft -or $b.pr -ne $a.pr){throw 'PILOT_RECEIPT_BINDING'}
  Assert-BridgeReportReceipt $c $b
  foreach($x in @($q,$a,$b)){if($x.branch -cne $p.branch -or $x.head -cne $p.head){throw 'PILOT_PUBLICATION_BINDING'}}
 }
 foreach($f in @(Get-ChildItem -LiteralPath $Guard.state -Force)){
  if($f.Name -cin @('initialized.json','approvals','corrections','results','journal')){continue}
  if(-not $expected.ContainsKey($f.Name)){throw 'PILOT_UNRECONCILED_STATE'}
 }
}
function Assert-BridgePilotEnvironment([string]$TrustedDirectory,[string]$CodexVersion){
 Assert-BridgeGuardDirectory $TrustedDirectory
 foreach($n in @('OPENAI_API_KEY','CODEX_API_KEY','GH_TOKEN','GITHUB_TOKEN','GH_HOST','GH_REPO','GIT_DIR','GIT_WORK_TREE','GIT_INDEX_FILE','GIT_OBJECT_DIRECTORY','GIT_ALTERNATE_OBJECT_DIRECTORIES','GIT_CONFIG','GIT_CONFIG_COUNT','GIT_CONFIG_PARAMETERS','GIT_TEMPLATE_DIR','GIT_SSH','GIT_SSH_COMMAND','GIT_ASKPASS','GIT_EXTERNAL_DIFF','GIT_CONFIG_GLOBAL','GIT_CONFIG_SYSTEM','GIT_CONFIG_NOSYSTEM','GIT_COMMON_DIR','GIT_NAMESPACE','GIT_EXEC_PATH','GH_CONFIG_DIR','GH_ENTERPRISE_TOKEN','GITHUB_ENTERPRISE_TOKEN','HTTP_PROXY','HTTPS_PROXY','ALL_PROXY','NO_PROXY','GIT_SSL_CAINFO','GIT_SSL_CAPATH','SSL_CERT_FILE','SSL_CERT_DIR','CURL_CA_BUNDLE')){
  if([Environment]::GetEnvironmentVariable($n)){throw "PILOT_ENVIRONMENT_REJECTED: $n"}
 }
 foreach($entry in @(Get-ChildItem Env:)){
  if($entry.Name -match '^(GIT_CONFIG_KEY_|GIT_CONFIG_VALUE_|GIT_TRACE|GIT_SSL_NO_VERIFY|GIT_PROXY_COMMAND|GH_DEBUG)'){throw "PILOT_ENVIRONMENT_REJECTED: $($entry.Name)"}
 }
 $identities=@{}
 foreach($n in @('git.exe','gh.exe','codex.exe')){
  if($n -ceq 'codex.exe'){$exe=Get-BridgePilotCodexPath $CodexVersion}
  else{$exe=(Get-Command $n -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source}
  $identity=Get-BridgeExecutableIdentity $n $exe
  $identities[$n]=$identity
  Write-Host "$n : $($identity.path)"
  Write-Host ('SHA256: '+$identity.sha256)
 }
 Set-BridgeExecutableBindings $identities
}

function Invoke-BridgeIsolatedGitEnvironment([scriptblock]$Action){
 $settings=@{GIT_CONFIG_NOSYSTEM='1';GIT_CONFIG_GLOBAL='NUL';GIT_TERMINAL_PROMPT='0';GIT_LFS_SKIP_SMUDGE='1'}
 $previous=@{}
 foreach($n in $settings.Keys){$previous[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
 try{
  foreach($n in $settings.Keys){[Environment]::SetEnvironmentVariable($n,$settings[$n],'Process')}
  & $Action
 }finally{
  foreach($n in $settings.Keys){[Environment]::SetEnvironmentVariable($n,$previous[$n],'Process')}
 }
}
function Assert-BridgeIsolatedGitConfig([string]$TrustedDirectory){
 $git=Get-BridgeBoundExecutable 'git.exe'
 $r=Invoke-BridgeSupervisedProcess $git 'config --no-includes --list --name-only' $TrustedDirectory '' 30
 if($r.status -cne 'EXITED' -or $r.exitCode -ne 0 -or $r.termination -cne 'NOT_REQUIRED'){throw 'PILOT_CONFIG_READ'}
 foreach($key in ($r.stdout -split '\r?\n')){
  if($key -match '^(filter\.|url\.|include\.|includeif\.|core\.(sshcommand|fsmonitor|hookspath|attributesfile|worktree|gitproxy|pager)|diff\..*\.(command|textconv)|alias\.|credential\.(.*\.)?helper)'){throw "PILOT_CONFIG_REJECTED: $key"}
 }
}

function Assert-BridgeTrustedBlobs([string]$Directory,[string]$Revision){
 Assert-BridgeGuardDirectory $Directory
 if($Revision -cnotmatch '\A[a-f0-9]{40}\z'){throw 'EXPECTED_REVISION_REQUIRED'}
 $root=Invoke-BridgePublicationGit $Directory 'rev-parse --show-toplevel'
 if($root -isnot [string] -or -not [IO.Path]::IsPathRooted($root)){throw 'TRUSTED_ROOT'}
 $Directory=[IO.Path]::GetFullPath($root)
 Assert-BridgeGuardDirectory $Directory
 $tree=Invoke-BridgePublicationGit $Directory ('ls-tree -r '+$Revision+' -- tools/bridge/')
 if($tree -isnot [string]){throw 'TRUSTED_TREE_FORMAT'}
 if($tree -ceq ''){throw 'TRUSTED_TREE_EMPTY'}
 $entries=@($tree -split '\r?\n')
 if($entries.Count -gt 1000){throw 'TRUSTED_TREE_LIMIT'}
 foreach($entry in $entries){
  if($entry -cnotmatch '\A100644 blob ([a-f0-9]{40})\t(tools/bridge/[A-Za-z0-9._/-]+)\z'){throw 'TRUSTED_TREE_ENTRY'}
  $hash=$Matches[1];$relative=$Matches[2]
  if(@($relative.Split('/')|Where-Object {$_ -cin @('','.','..')}).Count -ne 0){throw 'TRUSTED_TREE_PATH'}
  $file=Join-Path $Directory $relative
  Assert-BridgeGuardDirectory ([IO.Path]::GetDirectoryName($file))
  $item=Get-Item -LiteralPath $file -Force -ErrorAction Stop
  if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'TRUSTED_BLOB_TYPE'}
  Assert-BridgeSingleLink $file
  $actual=Invoke-BridgePublicationGit $Directory ('hash-object --no-filters -- '+$relative)
  if($actual -cne $hash){throw 'TRUSTED_BLOB_MISMATCH'}
 }
}

function Assert-BridgeTrustedRevision([string]$Directory,[string]$ExpectedRevision){
 if($ExpectedRevision -cnotmatch '\A[a-f0-9]{40}\z'){throw 'EXPECTED_REVISION_REQUIRED'}
 $actual=Invoke-BridgePublicationGit $Directory 'rev-parse HEAD'
 if($actual -cne $ExpectedRevision){throw 'TRUSTED_REVISION_MISMATCH'}
 $status=Invoke-BridgePublicationGit $Directory 'status --porcelain --untracked-files=all --ignored'
 if($status -isnot [string] -or $status -cne ''){
  # Local diagnostics only; never publish status paths or file contents remotely.
  if($null -eq $status){Write-Host 'TRUSTED_STATUS_TYPE: null'}
  else{Write-Host ('TRUSTED_STATUS_TYPE: '+$status.GetType().FullName)}
  if($status -is [string]){
   Write-Host ('TRUSTED_STATUS_LENGTH: '+$status.Length)
   Write-Host ('TRUSTED_STATUS_JSON: '+(ConvertTo-Json -InputObject $status -Compress))
  }
  throw 'TRUSTED_TREE_DIRTY'
 }
 Assert-BridgeTrustedBlobs $Directory $ExpectedRevision
 Write-Host "REVISION: $actual"
}
