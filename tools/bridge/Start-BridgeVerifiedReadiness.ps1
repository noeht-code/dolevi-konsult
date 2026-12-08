param(
 [Parameter(Mandatory=$true)][string]$RepositoryRoot,
 [Parameter(Mandatory=$true)][string]$VerifierPath,
 [Parameter(Mandatory=$true)][string]$ManifestPath,
 [Parameter(Mandatory=$true)][string]$ExpectedVerifierSha256,
 [Parameter(Mandatory=$true)][string]$ExpectedManifestSha256,
 [Parameter(Mandatory=$true)][string]$ExpectedRevision,
 [Parameter(Mandatory=$true)][string]$CodexVersion,
 [ValidateSet('Readiness','ApproveExecutables','InitializeState','AttendedPilot')][string]$Operation='Readiness',
 [int]$Issue=0,
 [switch]$Rotate
)
$ErrorActionPreference='Stop'
# Authenticate this launcher independently before executing it.
# Fixed operation dispatch; mutation entry points retain their independent gates.
if($Operation -cnotin @('Readiness','ApproveExecutables','InitializeState','AttendedPilot')){throw 'BOOTSTRAP_OPERATION'}
if(($Operation -ceq 'AttendedPilot' -and $Issue -le 0) -or ($Operation -cne 'AttendedPilot' -and $PSBoundParameters.ContainsKey('Issue')) -or ($Operation -cne 'ApproveExecutables' -and $PSBoundParameters.ContainsKey('Rotate'))){throw 'BOOTSTRAP_OPERATION_ARGUMENT'}
function Get-PlainBootstrapItem([string]$Path){
 if($Path -cnotmatch '\A[A-Za-z]:\\[^:]+\z'){throw 'BOOTSTRAP_PATH'}
 $item=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 $cursor=$item
 while($null -ne $cursor){
  if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'BOOTSTRAP_REPARSE'}
  if($cursor.PSIsContainer){$cursor=$cursor.Parent}else{$cursor=$cursor.Directory}
 }
 return $item
}
if($ExpectedVerifierSha256 -cnotmatch '\A[a-fA-F0-9]{64}\z' -or $ExpectedManifestSha256 -cnotmatch '\A[a-fA-F0-9]{64}\z' -or $ExpectedRevision -cnotmatch '\A[a-f0-9]{40}\z' -or $CodexVersion -cnotmatch '\A[0-9]+\.[0-9]+\.[0-9]+\z'){throw 'BOOTSTRAP_IDENTITY'}
$root=Get-PlainBootstrapItem $RepositoryRoot
if(-not $root.PSIsContainer){throw 'BOOTSTRAP_ROOT'}
$prefix=$root.FullName.TrimEnd([char]92)+[char]92
$launcher=Get-PlainBootstrapItem $PSCommandPath
$verifier=Get-PlainBootstrapItem $VerifierPath
$manifest=Get-PlainBootstrapItem $ManifestPath
foreach($item in @($launcher,$verifier,$manifest)){
 if($item.PSIsContainer -or $item.FullName.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){throw 'BOOTSTRAP_EXTERNAL_REQUIRED'}
}
if($verifier.Extension -ine '.ps1' -or $verifier.Length -gt 262144){throw 'BOOTSTRAP_VERIFIER_TYPE'}
if((Get-FileHash -LiteralPath $verifier.FullName -Algorithm SHA256).Hash -ine $ExpectedVerifierSha256){throw 'BOOTSTRAP_VERIFIER_HASH'}
& $verifier.FullName -RepositoryRoot $root.FullName -ManifestPath $manifest.FullName -ExpectedManifestSha256 $ExpectedManifestSha256
Write-Host 'BOOTSTRAP INVENTORY PASS (READ ONLY)'
& (Join-Path $root.FullName 'tools\bridge\Test-BridgePilotHostReadiness.ps1') -ExpectedRevision $ExpectedRevision -CodexVersion $CodexVersion
Write-Host 'BOOTSTRAP READINESS PASS (READ ONLY)'

switch -CaseSensitive ($Operation){
 'Readiness' { }
 'ApproveExecutables' { & (Join-Path $root.FullName 'tools\bridge\Approve-BridgePilotExecutables.ps1') -ExpectedRevision $ExpectedRevision -CodexVersion $CodexVersion -Rotate:$Rotate }
 'InitializeState' { & (Join-Path $root.FullName 'tools\bridge\Initialize-BridgePilotState.ps1') -ExpectedRevision $ExpectedRevision -CodexVersion $CodexVersion }
 'AttendedPilot' { & (Join-Path $root.FullName 'tools\bridge\Invoke-BridgeAttendedPilot.ps1') -ExpectedRevision $ExpectedRevision -CodexVersion $CodexVersion -Issue $Issue }
 default { throw 'BOOTSTRAP_OPERATION' }
}
