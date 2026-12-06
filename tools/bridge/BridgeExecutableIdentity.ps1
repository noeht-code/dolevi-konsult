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
