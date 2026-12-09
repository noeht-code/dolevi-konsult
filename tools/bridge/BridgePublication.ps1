. (Join-Path $PSScriptRoot 'BridgeExecutableIdentity.ps1')
# Trusted host only. Publication workspace never exposed to Codex.
. (Join-Path $PSScriptRoot 'BridgeTrustedRunner.ps1')
function Invoke-BridgePublicationGit([string]$Directory,[string]$Arguments){
 $git=Get-BridgeBoundExecutable 'git.exe'
 $r=Invoke-BridgeSupervisedProcess $git ('-c core.hooksPath=NUL -c core.autocrlf=false '+$Arguments) $Directory '' 120
 if($r.status -cne 'EXITED' -or $r.exitCode -ne 0 -or $r.termination -cne 'NOT_REQUIRED'){throw ('PUBLICATION_GIT_FAILED status='+$r.status+' exit='+$r.exitCode+' termination='+$r.termination+' active='+$r.activeProcesses+' errorType='+$r.errorType+' hresult='+$r.errorHResult+' operation='+($Arguments -split ' ')[0])}
 return $r.stdout.TrimEnd([char[]]@([char]13,[char]10))
}
function New-BridgePublicationCommit([string]$Source,[string]$Destination,[string]$Base){
 $ErrorActionPreference='Stop'
 Assert-BridgeGuardDirectory $Source
 Assert-BridgeGuardDirectory $Destination
 if($Source -eq $Destination){throw 'PUBLICATION_WORKSPACE_ALIAS'}
 if((Get-BridgeFixtureInspection $Source $Base).outcome -cne 'PASS'){throw 'SOURCE_NOT_VERIFIED'}
 if((Invoke-BridgePublicationGit $Destination 'rev-parse HEAD') -cne $Base -or (Invoke-BridgePublicationGit $Destination 'status --porcelain --untracked-files=all --ignored') -cne ''){throw 'PUBLICATION_BASE'}
 $target=Join-Path $Destination 'bridge-pr-smoke.txt'
 if(Test-Path -LiteralPath $target){throw 'PUBLICATION_FILE_EXISTS'}
 $bytes=[IO.File]::ReadAllBytes((Join-Path $Source 'bridge-pr-smoke.txt'))
 $expected='DOLEVI BRIDGE PR TEST'
 $allowed=@($expected,($expected+[char]10),($expected+[char]13+[char]10))|ForEach-Object{[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($_))}
 if([Convert]::ToBase64String($bytes) -cnotin $allowed){throw 'PUBLICATION_BYTES'}
 $s=[IO.File]::Open($target,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$s.Write($bytes,0,$bytes.Length);$s.Flush($true)}finally{$s.Dispose()}
 $blob=Invoke-BridgePublicationGit $Destination 'hash-object -w --no-filters bridge-pr-smoke.txt'
 if($blob -cnotmatch '\A[a-f0-9]{40}\z'){throw 'BLOB_ID'}
 Invoke-BridgePublicationGit $Destination "update-index --add --cacheinfo 100644,$blob,bridge-pr-smoke.txt"|Out-Null
 Invoke-BridgePublicationGit $Destination '-c user.name="Dolevi Bridge" -c user.email=bridge@users.noreply.github.com -c commit.gpgsign=false commit -m "Bridge v0.6 fixture pilot"'|Out-Null
 $head=Invoke-BridgePublicationGit $Destination 'rev-parse HEAD'
 if($head -cnotmatch '\A[a-f0-9]{40}\z' -or (Invoke-BridgePublicationGit $Destination 'rev-list --parents -n 1 HEAD') -cne "$head $Base"){throw 'PUBLICATION_PARENT'}
 if((Invoke-BridgePublicationGit $Destination "diff-tree --no-commit-id --name-status -r $Base $head") -cne ('A'+[char]9+'bridge-pr-smoke.txt')){throw 'PUBLICATION_DIFF'}
 if((Invoke-BridgePublicationGit $Destination 'ls-tree HEAD -- bridge-pr-smoke.txt') -cne ("100644 blob $blob"+[char]9+'bridge-pr-smoke.txt')){throw 'PUBLICATION_TREE'}
 if((Invoke-BridgePublicationGit $Destination 'status --porcelain --untracked-files=all --ignored') -cne ''){throw 'PUBLICATION_DIRTY'}
 return @{head=$head;blob=$blob;base=$Base}
}
function Assert-BridgePublishedRef($Receipt,[string]$Branch,[string]$Head){
 if($Receipt.ref -cne "refs/heads/$Branch" -or $Receipt.object.type -cne 'commit' -or $Receipt.object.sha -cne $Head){throw 'REMOTE_REF_MISMATCH'}
}
function Assert-BridgePublishedPR($Receipt,[string]$Branch,[string]$Head,[string]$Base){
 if($Receipt.number -le 0 -or $Receipt.draft -isnot [bool] -or -not $Receipt.draft -or $Receipt.state -cne 'open' -or $Receipt.head.ref -cne $Branch -or $Receipt.head.sha -cne $Head -or $Receipt.base.ref -cne 'develop/1.10.0' -or $Receipt.base.sha -cne $Base -or $Receipt.head.repo.full_name -cne 'noeht-code/dolevi-konsult' -or $Receipt.base.repo.full_name -cne 'noeht-code/dolevi-konsult'){throw 'REMOTE_PR_MISMATCH'}
}
