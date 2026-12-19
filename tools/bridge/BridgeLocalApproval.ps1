# Local approval persistence. Caller must hold the existing exclusive worker lock.
. (Join-Path $PSScriptRoot 'BridgeObservedEvidence.ps1')

function Get-BridgeLocalApprovalPath {
 param([string]$StateDirectory,[int]$Issue)
 if($Issue -le 0){throw 'Invalid issue'}
 $dir=Get-Item -LiteralPath $StateDirectory -Force -ErrorAction Stop
 if(-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid state directory'}
 Join-Path $dir.FullName ("correction-{0}.approval.json" -f $Issue)
}
function Save-BridgeLocalApproval {
 param([string]$StateDirectory,$Evidence,[string]$Decision,[datetimeoffset]$Now)
 $approval=New-BridgeObservedApproval $Evidence $Decision $Now
 $path=Get-BridgeLocalApprovalPath $StateDirectory $Evidence.issue
 $marker=Join-Path $StateDirectory ("correction-{0}.consumed" -f $Evidence.issue)
 if(Test-Path -LiteralPath $marker){throw 'Correction already consumed'}
 $temp=Join-Path $StateDirectory ([guid]::NewGuid().ToString()+'.tmp')
 try{
  $bytes=[Text.Encoding]::UTF8.GetBytes(($approval|ConvertTo-Json -Compress))
  $stream=[IO.File]::Open($temp,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  try{$stream.Write($bytes,0,$bytes.Length);$stream.Flush($true)}finally{$stream.Dispose()}
  # Move without overwrite; a crash before move leaves no usable approval.
  [IO.File]::Move($temp,$path)
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}}
 return $path
}
function Read-BridgeLocalApproval {
 param([string]$StateDirectory,[int]$Issue)
 $path=Get-BridgeLocalApprovalPath $StateDirectory $Issue
 $file=Get-Item -LiteralPath $path -Force -ErrorAction Stop
 if($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -gt 8192){throw 'Invalid approval file'}
 $obj=[IO.File]::ReadAllText($path)|ConvertFrom-Json -ErrorAction Stop
 $record=@{}
 foreach($p in $obj.PSObject.Properties){$record[$p.Name]=$p.Value}
 if($record.schema -cne 'dolevi-observed-approval-1' -or $record.issue -ne $Issue){throw 'Invalid approval identity'}
 return $record
}
function Request-BridgeLocalApproval {
 param([string]$Root,[string]$StateDirectory,$Evidence)
 Assert-BridgeObservedEvidence $Evidence
 $fresh=New-BridgeObservedEvidence $Evidence.issue $Evidence.taskHash $Evidence.base (Get-BridgeFixtureInspection $Root $Evidence.base)
 if($fresh.digest -cne $Evidence.digest){throw 'Observed result changed'}
 Write-Host 'DOLEVI DEVELOPMENT BRIDGE v0.6.0'
 Write-Host ("Issue: {0}; attempt: 2; scope: bridge-pr-smoke.txt" -f $Evidence.issue)
 Write-Host ("Test: {0}; result: {1}; bytes: {2}" -f $Evidence.testId,$Evidence.outcome,$Evidence.observedLength)
 Write-Host ("Task hash: {0}; base: {1}" -f $Evidence.taskHash,$Evidence.base)
 Write-Host ("Observed hash: {0}; evidence digest: {1}" -f $Evidence.observedHash,$Evidence.digest)
 $decision=Read-Host 'Approve one correction (15 minutes)? Type JA'
 if($decision -cne 'JA'){throw 'Correction not approved'}
 $now=[datetimeoffset]::UtcNow
 $fresh=New-BridgeObservedEvidence $Evidence.issue $Evidence.taskHash $Evidence.base (Get-BridgeFixtureInspection $Root $Evidence.base)
 if($fresh.digest -cne $Evidence.digest){throw 'Observed result changed during approval'}
 Save-BridgeLocalApproval $StateDirectory $Evidence $decision $now
}
function Use-BridgeStoredApproval {
 param([string]$Root,[string]$StateDirectory,$Evidence,[string]$CurrentTaskHash,[string]$CurrentBase)
 $approval=Read-BridgeLocalApproval $StateDirectory $Evidence.issue
 Use-BridgeObservedApproval $Root $StateDirectory $Evidence $approval $CurrentTaskHash $CurrentBase ([datetimeoffset]::UtcNow)
}
