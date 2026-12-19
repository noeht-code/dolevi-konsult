$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeProcessSupervisor.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
$exe=Join-Path $PSHOME 'powershell.exe'
$root=[IO.Path]::GetTempPath()
function Run($Source,$Seconds=15,$InputText=''){
 $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Source))
 Invoke-BridgeSupervisedProcess $exe "-NoProfile -NonInteractive -EncodedCommand $encoded" $root $InputText $Seconds
}
$r=Run '[Console]::WriteLine("hello"); [Console]::Error.WriteLine("warning"); exit 0'
Check ($r.status -eq 'EXITED' -and $r.exitCode -eq 0) 'Normal exit'
Check ($r.stdout.Trim() -ceq 'hello') 'Separate stdout'
Check ($r.stderr.Trim() -ceq 'warning') 'Separate stderr'
$r=Run '$line=[Console]::ReadLine(); [Console]::WriteLine($line)' 15 'BRIDGE INPUT'
Check ($r.status -eq 'EXITED' -and $r.stdout.Trim() -ceq 'BRIDGE INPUT') 'Input delivery'
$r=Run 'exit 7'
Check ($r.status -eq 'NONZERO_EXIT' -and $r.exitCode -eq 7) 'Nonzero exit'
$r=Invoke-BridgeSupervisedProcess (Join-Path $root ([guid]::NewGuid().ToString()+'.exe')) '' $root
Check ($r.status -eq 'PROCESS_ERROR') 'Start failure'
$clock=[Diagnostics.Stopwatch]::StartNew()
$r=Run 'Start-Sleep -Seconds 60' 2
Check ($r.status -eq 'TIMEOUT') 'Timeout'
Check ($r.termination -eq 'JOB_EMPTY_CONFIRMED') 'Job empty confirmed'
Check ($clock.Elapsed.TotalSeconds -lt 20) 'Bounded timeout handling'
$r=Run '[Console]::Write("a"*100000); [Console]::Error.Write("b"*100000)'
Check ($r.status -eq 'EXITED' -and $r.stdout.Length -eq 100000 -and $r.stderr.Length -eq 100000) 'Concurrent stream drain'
$r=Run 'exit 0'
Check ($r.status -eq 'EXITED' -and $r.exitCode -eq 0) 'Immediate exit without input'
foreach($source in @('[Console]::Write("a"*100000)','[Console]::Error.Write("b"*100000)')){
 $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($source))
 $r=Invoke-BridgeSupervisedProcess $exe "-NoProfile -NonInteractive -EncodedCommand $encoded" $root '' 15 1024
 Check ($r.status -eq 'OUTPUT_LIMIT' -and $r.stdout -eq '' -and $r.stderr -eq '') "Reject oversized stream $source"
}
$marker=Join-Path $root ('bridge-child-'+[guid]::NewGuid()+'.txt')
try{
 $source='$p=Start-Process -FilePath (Join-Path $PSHOME "powershell.exe") -ArgumentList "-NoProfile -NonInteractive -Command Start-Sleep -Seconds 60" -PassThru; [IO.File]::WriteAllText("'+$marker+'",$p.Id.ToString()); Start-Sleep -Seconds 60'
 $r=Run $source 5
 Check (Test-Path -LiteralPath $marker) 'Integrated child launched'
 Check ($r.status -eq 'TIMEOUT' -and $r.termination -eq 'JOB_EMPTY_CONFIRMED') 'Integrated timeout empties job'
 $child=Get-Process -Id ([int][IO.File]::ReadAllText($marker)) -ErrorAction SilentlyContinue
 Check ($null -eq $child -or $child.HasExited) 'Integrated child no longer running'
}finally{Remove-Item -LiteralPath $marker -ErrorAction SilentlyContinue}
$clock=[Diagnostics.Stopwatch]::StartNew()
$r=Run 'Start-Sleep -Seconds 60' 2 ([string][char]0x20ac * 4096)
Check ($r.status -eq 'TIMEOUT' -and $r.termination -eq 'JOB_EMPTY_CONFIRMED') 'Unread input timeout'
Check ($clock.Elapsed.TotalSeconds -lt 15) 'Unread input bounded cleanup'
$r=Run '[Console]::Write("a"*100000); $line=[Console]::ReadLine(); [Console]::WriteLine($line)' 15 ('x'*4096)
Check ($r.status -eq 'EXITED' -and $r.stdout.Trim().Length -eq 104096) 'Concurrent input and output'
$r=Run 'exit 0' 15 ('x'*4097)
Check ($r.status -eq 'PROCESS_ERROR') 'Reject excessive input'
$script:BridgePipeCleanupBlocked=$true
$r=Run 'exit 0'
Check ($r.status -eq 'CLEANUP_BLOCKED' -and $r.termination -eq 'UNCONFIRMED') 'Cleanup latch rejects next launch'
$script:BridgePipeCleanupBlocked=$false
$git=(Get-Command git.exe -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source
$settled=0
for($i=0;$i -lt 100;$i++){
 $r=Invoke-BridgeSupervisedProcess $git '--version' $root '' 15
 if($r.status -cne 'EXITED' -or $r.exitCode -ne 0 -or $r.activeProcesses -ne 0 -or $r.termination -cne 'NOT_REQUIRED'){throw ('Git stress failed iteration '+$i+' status='+$r.status+' active='+$r.activeProcesses)}
 if($r.initialActiveProcesses -gt 0){$settled++}
}
Check $true "100 short Git processes; natural settlements=$settled"
# A child with separate redirected streams must not be mistaken for an empty job.
$dir=Join-Path $root ('bridge-settle-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
try{
 $source='$p=Start-Process -FilePath (Join-Path $PSHOME "powershell.exe") -ArgumentList "-NoProfile -NonInteractive -Command Start-Sleep -Seconds 60" -RedirectStandardOutput "'+(Join-Path $dir 'out')+'" -RedirectStandardError "'+(Join-Path $dir 'err')+'" -PassThru; exit 0'
 $r=Run $source 10
 Check ($r.status -in @('DESCENDANTS_ACTIVE','OUTPUT_TIMEOUT') -and $r.termination -eq 'JOB_EMPTY_CONFIRMED') 'Persistent child rejected and job emptied'
}finally{Remove-Item -LiteralPath $dir -Recurse -Force}
Write-Host 'PROCESS SUPERVISOR TESTS PASS'
