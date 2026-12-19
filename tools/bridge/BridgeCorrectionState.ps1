# Local correction state primitives. Not a runner; no Codex or GitHub actions.
. (Join-Path $PSScriptRoot 'BridgeCorrectionChecks.ps1')

function Get-BridgeEvidenceDigest {
 param([int]$Issue,[string]$TaskHash,[string]$Base)
 if($Issue -le 0 -or $TaskHash -cnotmatch '^[a-f0-9]{64}$' -or $Base -cnotmatch '^[a-f0-9]{40}$'){throw 'Invalid evidence identity'}
 $canonical="dolevi-correction-evidence-1|$Issue|$TaskHash|$Base|1|bridge-pr-smoke.txt|FIXTURE_CONTENT_FAIL|FIXTURE_EXPECTED_CONTENT"
 $sha=[Security.Cryptography.SHA256]::Create()
 try{return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($canonical)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function New-BridgeFixtureEvidence {
 param([int]$Issue,[string]$TaskHash,[string]$Base)
 # Caller must independently establish content-only failure after scope checks.
 @{schema='dolevi-correction-evidence-1';issue=$Issue;taskHash=$TaskHash;base=$Base;attempt=1;scope='bridge-pr-smoke.txt';outcome='FIXTURE_CONTENT_FAIL';testId='FIXTURE_EXPECTED_CONTENT';digest=(Get-BridgeEvidenceDigest $Issue $TaskHash $Base)}
}
function Assert-BridgeEvidence {
 param($Evidence)
 if($Evidence.schema -cne 'dolevi-correction-evidence-1' -or $Evidence.attempt -ne 1 -or $Evidence.scope -cne 'bridge-pr-smoke.txt' -or $Evidence.outcome -cne 'FIXTURE_CONTENT_FAIL' -or $Evidence.testId -cne 'FIXTURE_EXPECTED_CONTENT'){throw 'Invalid evidence'}
 if($Evidence.digest -cne (Get-BridgeEvidenceDigest $Evidence.issue $Evidence.taskHash $Evidence.base)){throw 'Evidence digest mismatch'}
}
function New-BridgeCorrectionApprovalRecord {
 param($Evidence,[string]$Decision,[datetimeoffset]$Now)
 # Interactive caller must obtain JA locally; this primitive is not proof of human authorization.
 Assert-BridgeEvidence $Evidence
 if($Decision -cne 'JA'){throw 'Correction not approved'}
 @{schema='dolevi-correction-approval-1';issue=$Evidence.issue;taskHash=$Evidence.taskHash;base=$Evidence.base;scope=$Evidence.scope;attempt=2;evidenceDigest=$Evidence.digest;decision='JA';consumed=$false;expiresUtc=$Now.ToUniversalTime().AddMinutes(15).ToString('o')}
}
function Use-BridgeCorrectionApproval {
 param([string]$StateDirectory,$Evidence,$Approval,[string]$CurrentTaskHash,[string]$CurrentBase,[datetimeoffset]$Now)
 # Caller must hold worker lock, verify local provenance and freshly fetch task/base.
 Assert-BridgeEvidence $Evidence
 if(-not (Test-BridgeCorrectionBinding $Evidence $Approval $CurrentTaskHash $CurrentBase $Now)){throw 'Invalid correction approval'}
 if(-not [IO.Directory]::Exists($StateDirectory)){throw 'Missing trusted state directory'}
 $path=Join-Path $StateDirectory ("correction-{0}.consumed" -f $Evidence.issue)
 # CreateNew is exclusive. Never remove this marker on failure or crash.
 $stream=[IO.File]::Open($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{
  $bytes=[Text.Encoding]::UTF8.GetBytes($Evidence.digest)
  $stream.Write($bytes,0,$bytes.Length)
  $stream.Flush($true)
 }finally{$stream.Dispose()}
 return $true
}
