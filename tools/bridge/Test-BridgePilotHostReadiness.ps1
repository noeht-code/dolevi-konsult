$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgePilotPreflight.ps1')
$git=(Get-Command git.exe -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source
$revision=Invoke-BridgePublicationGit $PSScriptRoot 'rev-parse HEAD'
Write-Host "REVISION: $revision"
if((Invoke-BridgePublicationGit $PSScriptRoot 'status --porcelain --untracked-files=all --ignored') -cne ''){throw 'TRUSTED_TREE_DIRTY'}
try{Assert-BridgePilotEnvironment $PSScriptRoot;Write-Host 'HOST ENVIRONMENT PASS'}catch{Write-Host ('HOST ENVIRONMENT BLOCKED: '+$_.Exception.Message);exit 2}
$raw=Invoke-BridgeHostGh $PSScriptRoot 'api --method GET repos/noeht-code/dolevi-konsult/git/ref/heads/develop/1.10.0'
$r=ConvertFrom-Json -InputObject $raw
if($r.ref -cne 'refs/heads/develop/1.10.0' -or $r.object.type -cne 'commit' -or $r.object.sha -cnotmatch '\A[a-f0-9]{40}\z'){throw 'REMOTE_REF_INVALID'}
Write-Host ('REMOTE BASE: '+$r.object.sha)
Write-Host 'HOST READINESS PASS (READ ONLY)'
