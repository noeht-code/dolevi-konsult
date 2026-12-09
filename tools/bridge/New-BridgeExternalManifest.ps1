param(
 [Parameter(Mandatory=$true)][string]$RepositoryRoot,
 [Parameter(Mandatory=$true)][string]$Revision,
 [Parameter(Mandatory=$true)][string]$GitPath,
 [Parameter(Mandatory=$true)][string]$GitSha256,
 [Parameter(Mandatory=$true)][string]$OutputPath
)
$ErrorActionPreference='Stop'
# Run only in an independently trusted release environment.
if($Revision -cnotmatch '\A[a-f0-9]{40}\z' -or $GitSha256 -notmatch '\A[a-f0-9]{64}\z'){throw 'ISSUANCE_IDENTITY'}
function Assert-IssuancePlainPath([string]$Path,[bool]$Directory){
 $item=Get-Item -LiteralPath $Path -Force -ErrorAction Stop
 if($item.PSIsContainer -ne $Directory){throw 'ISSUANCE_PATH_TYPE'}
 $current=$item
 while($null -ne $current){
  if($current.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'ISSUANCE_REPARSE'}
  if($current.PSIsContainer){$current=$current.Parent}else{$current=$current.Directory}
 }
 return $item.FullName
}
$root=Assert-IssuancePlainPath ([IO.Path]::GetFullPath($RepositoryRoot)) $true
# Check the literal leaf before Windows device-path normalization.
$literalLeaf=($OutputPath -split '[\\/]')[-1]
if($literalLeaf -cnotmatch '\A[A-Za-z0-9_-][A-Za-z0-9._-]*\.txt\z' -or $literalLeaf -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'){throw 'ISSUANCE_OUTPUT_NAME'}
$out=[IO.Path]::GetFullPath($OutputPath)
$parent=Assert-IssuancePlainPath ([IO.Path]::GetDirectoryName($out)) $true
$name=[IO.Path]::GetFileName($out)
if($name -cnotmatch '\A[A-Za-z0-9_-][A-Za-z0-9._-]*\.txt\z' -or $name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'){throw 'ISSUANCE_OUTPUT_NAME'}
$out=Join-Path $parent $name
if($out.StartsWith($root.TrimEnd([char]92)+[char]92,[StringComparison]::OrdinalIgnoreCase)){throw 'ISSUANCE_INTERNAL_OUTPUT'}
if(-not [IO.Path]::IsPathRooted($GitPath) -or [IO.Path]::GetFileName($GitPath) -ine 'git.exe'){throw 'ISSUANCE_GIT_PATH'}
$GitPath=Assert-IssuancePlainPath $GitPath $false
if((Get-FileHash -LiteralPath $GitPath -Algorithm SHA256).Hash -ine $GitSha256){throw 'ISSUANCE_GIT_HASH'}
foreach($entry in Get-ChildItem Env:){
 if($entry.Name -match '^GIT_'){throw 'ISSUANCE_AMBIENT_GIT'}
}
function Read-GitBytes([string]$Arguments,[int]$Limit){
 $p=New-Object Diagnostics.Process
 $p.StartInfo.FileName=$GitPath
 $p.StartInfo.Arguments='--no-replace-objects -c core.hooksPath=NUL '+$Arguments
 $p.StartInfo.WorkingDirectory=$root
 $p.StartInfo.UseShellExecute=$false
 $p.StartInfo.CreateNoWindow=$true
 $p.StartInfo.RedirectStandardOutput=$true
 $p.StartInfo.RedirectStandardError=$true
 $p.StartInfo.EnvironmentVariables['GIT_CONFIG_NOSYSTEM']='1'
 $p.StartInfo.EnvironmentVariables['GIT_CONFIG_GLOBAL']='NUL'
 $p.StartInfo.EnvironmentVariables['GIT_TERMINAL_PROMPT']='0'
 $p.StartInfo.EnvironmentVariables['GIT_NO_LAZY_FETCH']='1'
 $memory=New-Object IO.MemoryStream
 $started=$false
 try{
  if(-not $p.Start()){throw 'ISSUANCE_START'}
  $started=$true
  $errBuffer=New-Object byte[] 4096
  $err=$p.StandardError.BaseStream.ReadAsync($errBuffer,0,$errBuffer.Length)
  $buffer=New-Object byte[] 8192
  $clock=[Diagnostics.Stopwatch]::StartNew()
  while($true){
   $read=$p.StandardOutput.BaseStream.ReadAsync($buffer,0,$buffer.Length)
   $remaining=30000-[int]$clock.ElapsedMilliseconds
   if($remaining -le 0 -or -not $read.Wait($remaining)){throw 'ISSUANCE_TIMEOUT'}
   $n=$read.Result
   if($n -eq 0){break}
   if($memory.Length+$n -gt $Limit){throw 'ISSUANCE_SIZE'}
   $memory.Write($buffer,0,$n)
  }
  $remaining=30000-[int]$clock.ElapsedMilliseconds
  if($remaining -le 0 -or -not $p.WaitForExit($remaining)){throw 'ISSUANCE_TIMEOUT'}
  $remaining=30000-[int]$clock.ElapsedMilliseconds
  if($remaining -le 0 -or -not $err.Wait($remaining)){throw 'ISSUANCE_TIMEOUT'}
  if($err.Result -ne 0 -or $p.ExitCode -ne 0){throw 'ISSUANCE_GIT_FAILED'}
  return ,($memory.ToArray())
 }finally{
  if($started -and -not $p.HasExited){$p.Kill();if(-not $p.WaitForExit(5000)){throw 'ISSUANCE_TERMINATION_UNCONFIRMED'}}
  $p.Dispose()
  $memory.Dispose()
 }
}
$type=[Text.Encoding]::ASCII.GetString((Read-GitBytes ('cat-file -t '+$Revision) 128)).Trim()
if($type -cne 'commit'){throw 'ISSUANCE_NOT_COMMIT'}
$tree=[Text.Encoding]::ASCII.GetString((Read-GitBytes ('ls-tree -r --full-tree '+$Revision+' -- tools/bridge/') 262144))
$entries=@{}
foreach($line in ($tree -split '\r?\n')){
 if($line -ceq ''){continue}
 if($line -cnotmatch '\A100644 blob ([a-f0-9]{40})\t(tools/bridge/[A-Za-z0-9._/-]+)\z'){throw 'ISSUANCE_TREE_ENTRY'}
 $blob=$Matches[1];$path=$Matches[2]
 if(@($path.Split('/')|Where-Object {$_ -cin @('','.','..')}).Count -ne 0 -or $entries.ContainsKey($path)){throw 'ISSUANCE_TREE_PATH'}
 $entries[$path]=$blob
 if($entries.Count -gt 1000){throw 'ISSUANCE_TREE_LIMIT'}
}
if($entries.Count -eq 0){throw 'ISSUANCE_EMPTY'}
[string[]]$paths=@($entries.Keys)
[Array]::Sort($paths,[StringComparer]::Ordinal)
$lines=New-Object 'System.Collections.Generic.List[string]'
$sha=[Security.Cryptography.SHA256]::Create()
try{
 foreach($path in $paths){
  $bytes=Read-GitBytes ('cat-file blob '+$entries[$path]) 4194304
  $digest=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','').ToLowerInvariant()
  $lines.Add($digest+'  '+$path)
 }
 $manifest=[Text.Encoding]::ASCII.GetBytes(($lines -join [char]10)+[char]10)
 $hash=[BitConverter]::ToString($sha.ComputeHash($manifest)).Replace('-','').ToLowerInvariant()
}finally{$sha.Dispose()}
$stream=[IO.File]::Open($out,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try{$stream.Write($manifest,0,$manifest.Length);$stream.Flush($true)}finally{$stream.Dispose()}
Write-Host ('REVISION: '+$Revision)
Write-Host ('MANIFEST SHA256: '+$hash)
Write-Host ('FILES: '+$paths.Count)
