# Trusted host only. No remote mutations.
. (Join-Path $PSScriptRoot 'BridgeTaskValidator.ps1')
. (Join-Path $PSScriptRoot 'BridgeProcessSupervisor.ps1')
function Convert-BridgeRemoteIdentity($Issue,[string]$IssueJson,[string]$RefJson){
 $ErrorActionPreference='Stop'
 if($IssueJson.Length -gt 32768 -or $RefJson.Length -gt 8192){throw 'REMOTE_SIZE'}
 $i=ConvertFrom-Json -InputObject $IssueJson
 $b=ConvertFrom-Json -InputObject $RefJson
 if($i -isnot [pscustomobject] -or $b -isnot [pscustomobject] -or $i.number -ne $Issue -or $i.pull_request -or $i.body -isnot [string] -or $i.user.login -isnot [string] -or $i.state -cne 'open' -or $i.repository_url -cne 'https://api.github.com/repos/noeht-code/dolevi-konsult' -or $b.ref -cne 'refs/heads/develop/1.10.0' -or $b.object.type -cne 'commit' -or $b.object.sha -isnot [string]){throw 'REMOTE_ENVELOPE'}
 Get-BridgeTaskIdentity $Issue 'noeht-code/dolevi-konsult' $i.user.login OPEN $i.body $b.object.sha
}
function Invoke-BridgeRemoteRead([string]$Executable,[string]$Arguments,[string]$TrustedDirectory){
 $r=Invoke-BridgeSupervisedProcess $Executable $Arguments $TrustedDirectory '' 60
 if($r.status -cne 'EXITED' -or $r.exitCode -ne 0 -or $r.termination -cne 'NOT_REQUIRED' -or $r.stdout -isnot [string]){throw 'REMOTE_READ_FAILED'}
 return $r.stdout
}
function Get-BridgeRemoteIdentity([int]$Issue,[string]$TrustedDirectory){
 $ErrorActionPreference='Stop'
 if($Issue -le 0){throw 'INVALID_ISSUE'}
 $gh=(Get-Command gh.exe -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source
 $i=Invoke-BridgeRemoteRead $gh "api --method GET repos/noeht-code/dolevi-konsult/issues/$Issue" $TrustedDirectory
 $b=Invoke-BridgeRemoteRead $gh 'api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/develop/1.10.0' $TrustedDirectory
 Convert-BridgeRemoteIdentity $Issue $i $b
}
function Assert-BridgeSameTask($Expected,$Observed){
 foreach($k in @('schema','issue','repository','taskId','mode','base','scope','taskHash')){
  if($null -eq $Expected[$k] -or $Expected[$k] -cne $Observed[$k]){throw 'TASK_CHANGED'}
 }
}
