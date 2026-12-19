# Observed evidence binding, separate from legacy component-only records.
. (Join-Path $PSScriptRoot 'BridgeCorrectionState.ps1')
. (Join-Path $PSScriptRoot 'BridgeFixtureInspection.ps1')

function New-BridgeObservedEvidence {
 param([int]$Issue,[string]$TaskHash,[string]$Base,$Inspection)
 $identity=Get-BridgeEvidenceDigest $Issue $TaskHash $Base
 if($Inspection.outcome -cne 'FIXTURE_CONTENT_FAIL' -or $Inspection.testId -cne 'FIXTURE_EXPECTED_CONTENT'){throw 'Not a correctable inspection'}
 if($Inspection.observedHash -cnotmatch '^[a-f0-9]{64}$' -or $Inspection.observedLength -isnot [int] -or $Inspection.observedLength -lt 0 -or $Inspection.observedLength -gt 4096){throw 'Invalid observed evidence'}
 $canonical="dolevi-observed-evidence-1|$identity|$($Inspection.observedHash)|$($Inspection.observedLength)"
 $sha=[Security.Cryptography.SHA256]::Create()
 try{$digest=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($canonical)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
 @{schema='dolevi-observed-evidence-1';issue=$Issue;taskHash=$TaskHash;base=$Base;attempt=1;scope='bridge-pr-smoke.txt';outcome=$Inspection.outcome;testId=$Inspection.testId;observedHash=$Inspection.observedHash;observedLength=$Inspection.observedLength;digest=$digest}
}
function Assert-BridgeObservedEvidence {
 param($Evidence)
 $expected=New-BridgeObservedEvidence $Evidence.issue $Evidence.taskHash $Evidence.base $Evidence
 if($Evidence.schema -cne $expected.schema -or $Evidence.attempt -ne 1 -or $Evidence.scope -cne $expected.scope -or $Evidence.digest -cne $expected.digest){throw 'Observed evidence mismatch'}
}
function New-BridgeObservedApproval {
 param($Evidence,[string]$Decision,[datetimeoffset]$Now)
 # Caller must obtain local interactive JA; this function alone is not authorization.
 Assert-BridgeObservedEvidence $Evidence
 if($Decision -cne 'JA'){throw 'Correction not approved'}
 @{schema='dolevi-observed-approval-1';issue=$Evidence.issue;taskHash=$Evidence.taskHash;base=$Evidence.base;scope=$Evidence.scope;attempt=2;evidenceDigest=$Evidence.digest;decision='JA';consumed=$false;expiresUtc=$Now.ToUniversalTime().AddMinutes(15).ToString('o')}
}
function Use-BridgeObservedApproval {
 param([string]$Root,[string]$StateDirectory,$Evidence,$Approval,[string]$CurrentTaskHash,[string]$CurrentBase,[datetimeoffset]$Now)
 # Caller must hold worker lock, establish trusted state provenance and freshly fetch task/base.
 Assert-BridgeObservedEvidence $Evidence
 if($Approval.schema -cne 'dolevi-observed-approval-1'){throw 'Wrong approval schema'}
 $fresh=New-BridgeObservedEvidence $Evidence.issue $CurrentTaskHash $CurrentBase (Get-BridgeFixtureInspection $Root $CurrentBase)
 if($fresh.digest -cne $Evidence.digest){throw 'Observed result changed'}
 # Adapt only after observed evidence has been independently rechecked.
 $legacy=New-BridgeFixtureEvidence $Evidence.issue $CurrentTaskHash $CurrentBase
 if($Approval.evidenceDigest -cne $fresh.digest){throw 'Approval evidence mismatch'}
 $adapted=@{}
 foreach($key in $Approval.Keys){$adapted[$key]=$Approval[$key]}
 $adapted.schema='dolevi-correction-approval-1'
 $adapted.evidenceDigest=$legacy.digest
 if(-not (Test-BridgeCorrectionBinding $legacy $adapted $CurrentTaskHash $CurrentBase $Now)){throw 'Invalid approval binding'}
 if(-not [IO.Directory]::Exists($StateDirectory)){throw 'Missing trusted state directory'}
 $path=Join-Path $StateDirectory ("correction-{0}.consumed" -f $Evidence.issue)
 $stream=[IO.File]::Open($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$bytes=[Text.Encoding]::UTF8.GetBytes($fresh.digest);$stream.Write($bytes,0,$bytes.Length);$stream.Flush($true)}finally{$stream.Dispose()}
 return $true
}
