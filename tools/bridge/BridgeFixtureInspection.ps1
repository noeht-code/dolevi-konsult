# Independent fixture inspection. Run from trusted code outside agent workspace.
function Get-BridgeFixtureInspection {
 param([string]$Root,[string]$Base)
 $result=@{outcome='UNKNOWN';testId='INSPECTION';observedHash='';observedLength=0}
 try {
  if($Base -cnotmatch '^[a-f0-9]{40}$'){ $result.outcome='BASE_FAIL';return $result }
  $head=@(git -C $Root rev-parse HEAD)
  if($LASTEXITCODE -ne 0){return $result}
  if($head.Count -ne 1 -or $head[0] -cne $Base){$result.outcome='BASE_FAIL';return $result}
  $changes=@(git -C $Root status --porcelain --untracked-files=all --ignored)
  if($LASTEXITCODE -ne 0){return $result}
  if($changes.Count -ne 1 -or $changes[0] -cne '?? bridge-pr-smoke.txt'){$result.outcome='SCOPE_FAIL';return $result}
  $file=Get-Item -LiteralPath (Join-Path $Root 'bridge-pr-smoke.txt') -Force -ErrorAction Stop
  if($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){$result.outcome='SECURITY_FAIL';return $result}
  if($file.Length -gt 4096){$result.outcome='SECURITY_FAIL';return $result}
  $bytes=[IO.File]::ReadAllBytes($file.FullName)
  if($bytes.Length -gt 4096){$result.outcome='SECURITY_FAIL';return $result}
  $sha=[Security.Cryptography.SHA256]::Create()
  try{$result.observedHash=([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
  $result.observedLength=$bytes.Length
  $result.testId='FIXTURE_EXPECTED_CONTENT'
  $expected=[Text.Encoding]::ASCII.GetBytes('DOLEVI BRIDGE PR TEST')
  $actual=[Convert]::ToBase64String($bytes)
  $allowed=@([Convert]::ToBase64String($expected),[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("DOLEVI BRIDGE PR TEST`n")),[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("DOLEVI BRIDGE PR TEST`r`n")))
  if($actual -cin $allowed){$result.outcome='PASS'}else{$result.outcome='FIXTURE_CONTENT_FAIL'}
  return $result
 }catch{return $result}
}
