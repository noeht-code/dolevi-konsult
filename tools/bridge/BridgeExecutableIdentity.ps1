# Trusted host inventory; not an authenticity or same-user security boundary.
function Get-BridgeExecutableIdentity([string]$Name,[string]$Path,[string]$ExpectedHash){
 if($Name -cnotin @('git.exe','gh.exe','codex.exe')){throw 'EXECUTABLE_NAME'}
 if(-not [IO.Path]::IsPathRooted($Path) -or [IO.Path]::GetFileName($Path) -cne $Name){throw 'EXECUTABLE_PATH'}
 $f=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'EXECUTABLE_FILE'}
 Assert-BridgeGuardDirectory $f.DirectoryName
 $hash=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
 if($ExpectedHash -and ($ExpectedHash -notmatch '\A[a-fA-F0-9]{64}\z' -or $hash -ne $ExpectedHash)){throw 'EXECUTABLE_HASH_CHANGED'}
 return @{name=$Name;path=$f.FullName;sha256=$hash}
}
function Get-BridgePilotCodexPath([string]$Version){
 if($Version -cnotmatch '\A[0-9]+\.[0-9]+\.[0-9]+\z'){throw 'CODEX_VERSION_REQUIRED'}
 return (Join-Path $HOME ('.codex\packages\standalone\releases\'+$Version+'-x86_64-pc-windows-msvc\bin\codex.exe'))
}

function Set-BridgeExecutableBindings($Identities){
 $next=@{}
 foreach($name in @('git.exe','gh.exe','codex.exe')){
  $i=$Identities[$name]
  if($null -eq $i -or $i.sha256 -notmatch '\A[a-fA-F0-9]{64}\z'){throw 'EXECUTABLE_BINDING_REQUIRED'}
  $next[$name]=Get-BridgeExecutableIdentity $name $i.path $i.sha256
 }
 $script:BridgeExecutableBindings=$next
}
function Get-BridgeBoundExecutable([string]$Name){
 if($null -eq $script:BridgeExecutableBindings){return (Get-Command $Name -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source}
 $i=$script:BridgeExecutableBindings[$Name]
 if($null -eq $i){throw 'EXECUTABLE_NOT_BOUND'}
 $verified=Get-BridgeExecutableIdentity $Name $i.path $i.sha256
 return $verified.path
}

function Save-BridgeExecutableApproval([string]$Directory,$Identities,[string]$Decision){
 if($Decision -cne 'JA'){throw 'EXECUTABLE_APPROVAL_DENIED'}
 Assert-BridgeGuardDirectory $Directory
 $records=@()
 foreach($name in @('git.exe','gh.exe','codex.exe')){
  $i=$Identities[$name]
  if($null -eq $i -or $i.sha256 -notmatch '\A[a-fA-F0-9]{64}\z'){throw 'EXECUTABLE_BINDING_REQUIRED'}
  $records+=Get-BridgeExecutableIdentity $name $i.path $i.sha256
 }
 Write-BridgeGuardRecord (Join-Path $Directory 'executables.json') @{schema='dolevi-executables-1';decision='JA';executables=$records}
}
function Read-BridgeExecutableApproval([string]$Directory){
 Assert-BridgeGuardDirectory $Directory
 if((Test-Path -LiteralPath (Join-Path $Directory 'executables-rotation-intent.json')) -or @(Get-ChildItem -LiteralPath $Directory -Filter 'executables-next-*.json' -Force).Count -gt 0){throw 'UNRECONCILED_EXECUTABLE_ROTATION'}
 $r=Read-BridgeGuardRecord (Join-Path $Directory 'executables.json')
 if($r.schema -cne 'dolevi-executables-1' -or $r.decision -cne 'JA' -or @($r.executables).Count -ne 3){throw 'EXECUTABLE_APPROVAL_INVALID'}
 $ids=@{}
 foreach($i in $r.executables){
  if($i.name -cnotin @('git.exe','gh.exe','codex.exe') -or $ids.ContainsKey($i.name) -or $i.sha256 -notmatch '\A[a-fA-F0-9]{64}\z'){throw 'EXECUTABLE_APPROVAL_INVALID'}
  $ids[$i.name]=Get-BridgeExecutableIdentity $i.name $i.path $i.sha256
 }
 return $ids
}
