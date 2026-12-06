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
