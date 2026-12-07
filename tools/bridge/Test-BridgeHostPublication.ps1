$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
function Check($ok,$name){if(-not $ok){throw $name};Write-Host "PASS: $name"}
function Reject([scriptblock]$action,[string]$reason){try{& $action|Out-Null;return $false}catch{if($_.Exception.Message -cne $reason){throw ('Expected '+$reason+'; observed '+$_.Exception.Message)};return $true}}
$script:fixtureBase='a'*40
$script:fixtureHead='b'*40
$script:fixtureBranch='bridge/v060-pilot-1-'+('c'*32)
$base=$script:fixtureBase
$head=$script:fixtureHead
$branch=$script:fixtureBranch
$script:mode='Normal'
$script:pushes=0
$script:posts=0
$script:reportPosts=0
$script:reportReads=0
$script:reportBody=''
function Assert-BridgeHostWorkspaceConfig([string]$Directory){}
function Get-BridgePushAuthArguments {return '-c credential.helper='}
function Invoke-BridgePublicationGit([string]$Directory,[string]$Arguments){
 switch -Wildcard ($Arguments){
  'rev-parse HEAD' {return $head}
  'rev-list --parents*' {return "$head $base"}
  'diff-tree*' {return ('A'+[char]9+'bridge-pr-smoke.txt')}
  'ls-tree*' {if($script:mode -eq 'BadBlob'){return 'wrong'};return $validTree}
  'status*' {return ''}
  'ls-remote*' {if($script:mode -eq 'Existing'){return "$head refs/heads/$branch"};return ''}
  '* push *' {$script:pushes++;return ''}
  default {throw 'UNEXPECTED_GIT_CALL'}
 }
}
function Invoke-BridgeHostGh([string]$Directory,[string]$Arguments,[string]$InputText=''){
 if($Arguments -ceq 'api --hostname github.com --method GET user'){
  if($script:mode -eq 'WrongAccount'){return '{"login":"other","type":"User"}'}
  if($script:mode -eq 'WrongType'){return '{"login":"noeht-code","type":"Bot"}'}
  if($script:mode -eq 'OversizedAccount'){return ('x'*32769)}
  return '{"login":"noeht-code","type":"User"}'
 }
 if($Arguments -ceq 'api --method POST repos/noeht-code/dolevi-konsult/issues/1/comments --input -'){
  $script:reportPosts++
  $script:reportBody=(ConvertFrom-Json -InputObject $InputText).body
  $comment=@{id=123;user=@{login='noeht-code'};body=$script:reportBody;issue_url='https://api.github.com/repos/noeht-code/dolevi-konsult/issues/1'}
  if($script:mode -eq 'BadReportPost'){$comment.id='123'}
  return ($comment|ConvertTo-Json -Depth 5 -Compress)
 }
 if($Arguments -ceq 'api --method GET repos/noeht-code/dolevi-konsult/issues/comments/123'){
  $script:reportReads++
  $comment=@{id=123;user=@{login='noeht-code'};body=$script:reportBody;issue_url='https://api.github.com/repos/noeht-code/dolevi-konsult/issues/1'}
  switch($script:mode){
   'BadReportBody'{$comment.body='changed'}
   'BadReportAuthor'{$comment.user.login='other'}
   'BadReportIssue'{$comment.issue_url+='2'}
   'BadReportId'{$comment.id=124}
  }
  return ($comment|ConvertTo-Json -Depth 5 -Compress)
 }
 if($Arguments -like '*git/ref/heads/develop/1.10.0'){
  $sha=$script:fixtureBase;if($script:mode -eq 'StaleBase'){$sha='d'*40}
  return (@{ref='refs/heads/develop/1.10.0';object=@{type='commit';sha=$sha}}|ConvertTo-Json -Depth 5 -Compress)
 }
 if($Arguments -like '*git/ref/heads/bridge/*'){
  $sha=$script:fixtureHead;if($script:mode -eq 'WrongRef'){$sha='d'*40}
  return (@{ref="refs/heads/$script:fixtureBranch";object=@{type='commit';sha=$sha}}|ConvertTo-Json -Depth 5 -Compress)
 }
 if($Arguments -ceq 'api --method POST repos/noeht-code/dolevi-konsult/pulls --input -'){$script:posts++;$mockNumber=7}
 elseif($Arguments -ceq 'api --method GET repos/noeht-code/dolevi-konsult/pulls/7'){$mockNumber=7;if($script:mode -eq 'WrongPR'){$mockNumber=8}}
 else{throw ('UNEXPECTED_GH_CALL: '+$Arguments)}
 $repo=@{full_name='noeht-code/dolevi-konsult'}
 return (@{number=$mockNumber;draft=$true;state='open';head=@{ref=$script:fixtureBranch;sha=$script:fixtureHead;repo=$repo};base=@{ref='develop/1.10.0';sha=$script:fixtureBase;repo=$repo}}|ConvertTo-Json -Depth 6 -Compress)
}
$validTree='100644 blob '+ '9852518bcf06eb90d4949067afee888bba9b1d07' +[char]9+'bridge-pr-smoke.txt'
$script:mode='BadBlob'
Check (Reject {Push-BridgeHostCommit 'unused' $branch $head $base} 'HOST_FIXTURE_BLOB') 'Wrong blob rejected'
$script:mode='StaleBase'
Check (Reject {Push-BridgeHostCommit 'unused' $branch $head $base} 'REMOTE_REF_MISMATCH') 'Stale remote base rejected'
$script:mode='Existing'
Check (Reject {Push-BridgeHostCommit 'unused' $branch $head $base} 'REMOTE_BRANCH_ALREADY_EXISTS') 'Existing remote branch rejected'
Check ($script:pushes -eq 0) 'No push for rejected preconditions'
$script:mode='WrongRef'
Check (Reject {Push-BridgeHostCommit 'unused' $branch $head $base} 'REMOTE_REF_MISMATCH') 'Wrong ref receipt rejected'
Check ($script:pushes -eq 1) 'No retry after wrong ref'
$script:mode='Normal'
$receipt=Push-BridgeHostCommit 'unused' $branch $head $base
Check ($receipt.object.sha -ceq $head) 'Matching ref accepted'
$script:mode='WrongPR'
Check (Reject {New-BridgeHostDraftPR 'unused' $branch $head $base} 'REMOTE_PR_NUMBER_MISMATCH') 'Wrong PR number rejected'
Check ($script:posts -eq 1) 'No retry after wrong PR'
$script:mode='Normal'
$pr=New-BridgeHostDraftPR 'unused' $branch $head $base
Check ($pr.number -eq 7) 'Matching draft PR accepted'
$beforePush=$script:pushes
$beforePost=$script:posts
$script:mode='WrongAccount'
Check (Reject {Push-BridgeHostCommit 'unused' $branch $head $base} 'GH_ACCOUNT_MISMATCH') 'Wrong account blocks push'
Check (Reject {New-BridgeHostDraftPR 'unused' $branch $head $base} 'GH_ACCOUNT_MISMATCH') 'Wrong account blocks PR'
Check (Reject {Send-BridgeHostReport 'unused' @{schema='dolevi-result-2';issue=1;taskHash=('a'*64);runId=('c'*32);status='PASS';branch=$branch;head=$head;pr=7;attempts=1;cleanup=$true}} 'GH_ACCOUNT_MISMATCH') 'Wrong account blocks report'
Check ($script:pushes -eq $beforePush -and $script:posts -eq $beforePost) 'No mutation on account rejection'
$script:mode='WrongType'
Check (Reject {Assert-BridgeHostAccount 'unused'} 'GH_ACCOUNT_MISMATCH') 'Non-user account rejected'
$script:mode='OversizedAccount'
Check (Reject {Assert-BridgeHostAccount 'unused'} 'GH_ACCOUNT_RESPONSE') 'Oversized account response rejected'
$script:mode='Normal'
Assert-BridgeHostAccount 'unused'
Check $true 'Expected account accepted'
$beforePost=$script:posts
$script:mode='StaleBase'
Check (Reject {New-BridgeHostDraftPR 'unused' $branch $head $base} 'REMOTE_REF_MISMATCH') 'Stale base blocks PR creation'
$script:mode='WrongRef'
Check (Reject {New-BridgeHostDraftPR 'unused' $branch $head $base} 'REMOTE_REF_MISMATCH') 'Changed published head blocks PR creation'
$script:mode='Normal'
Check (Reject {New-BridgeHostDraftPR 'unused' $branch $head 'invalid'} 'PUBLICATION_BASE_ID') 'Invalid base blocks PR creation'
Check ($script:posts -eq $beforePost) 'No PR POST on rejected refs'
Check ($script:reportPosts -eq 0) 'Wrong account never posts report'
$summary=@{schema='dolevi-result-2';issue=1;taskHash=('a'*64);runId=('c'*32);status='PASS';branch=$branch;head=$head;pr=7;attempts=1;cleanup=$true}
$script:mode='Normal'
$receipt=Send-BridgeHostReport 'unused' $summary
Assert-BridgeReportReceipt $receipt $summary
Check ($receipt.commentId -eq 123 -and $script:reportPosts -eq 1 -and $script:reportReads -eq 1) 'Report POST and GET verified'
$script:mode='BadReportPost'
Check (Reject {Send-BridgeHostReport 'unused' $summary} 'REPORT_RECEIPT') 'String POST comment ID rejected'
Check ($script:reportReads -eq 1) 'Invalid POST receipt prevents readback'
foreach($mode in @('BadReportBody','BadReportAuthor','BadReportIssue','BadReportId')){
 $script:mode=$mode
 Check (Reject {Send-BridgeHostReport 'unused' $summary} 'REPORT_READBACK') "$mode rejected"
}
Check ($script:reportPosts -eq 6 -and $script:reportReads -eq 5) 'No report retries'
Write-Host 'HOST PUBLICATION TESTS PASS: 30'
