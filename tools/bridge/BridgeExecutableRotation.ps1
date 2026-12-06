. (Join-Path $PSScriptRoot 'BridgeExecutableIdentity.ps1')
# Caller must hold both worker locks and establish trusted revision.
function Update-BridgeExecutableApproval([string]$Directory,$Identities,[string]$Decision,[string]$ExpectedOldHash){
 if($Decision -cne 'JA'){throw 'EXECUTABLE_APPROVAL_DENIED'}
 Assert-BridgeGuardDirectory $Directory
 $intent=Join-Path $Directory 'executables-rotation-intent.json'
 if(Test-Path -LiteralPath $intent){throw 'UNRECONCILED_EXECUTABLE_ROTATION'}
 $path=Join-Path $Directory 'executables.json'
 $old=Read-BridgeGuardRecord $path
 if($old.schema -cne 'dolevi-executables-1' -or $old.decision -cne 'JA' -or @($old.executables).Count -ne 3){throw 'EXECUTABLE_APPROVAL_INVALID'}
 if($ExpectedOldHash -notmatch '\A[a-fA-F0-9]{64}\z' -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $ExpectedOldHash){throw 'APPROVAL_RECORD_CHANGED'}
 $records=@()
 foreach($name in @('git.exe','gh.exe','codex.exe')){
  $i=$Identities[$name]
  if($null -eq $i -or $i.sha256 -notmatch '\A[a-fA-F0-9]{64}\z'){throw 'EXECUTABLE_BINDING_REQUIRED'}
  $records+=Get-BridgeExecutableIdentity $name $i.path $i.sha256
 }
 $id=[guid]::NewGuid().ToString('N')
 $temp=Join-Path $Directory ('executables-next-'+$id+'.json')
 $backup=Join-Path $Directory ('executables-previous-'+$id+'.json')
 Write-BridgeGuardRecord $temp @{schema='dolevi-executables-1';decision='JA';executables=$records}
 if((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $ExpectedOldHash){throw 'APPROVAL_RECORD_CHANGED'}
 Write-BridgeGuardRecord $intent @{schema='dolevi-executable-rotation-1';oldHash=$ExpectedOldHash;archive=[IO.Path]::GetFileName($backup)}
 [IO.File]::Replace($temp,$path,$backup)
 if((Get-FileHash -LiteralPath $backup -Algorithm SHA256).Hash -ne $ExpectedOldHash){throw 'APPROVAL_BACKUP_MISMATCH'}
 Set-BridgeExecutableBindings $Identities
 Remove-Item -LiteralPath $intent -Force -ErrorAction Stop
 Set-BridgeExecutableBindings (Read-BridgeExecutableApproval $Directory)
}
