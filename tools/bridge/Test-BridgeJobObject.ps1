$ErrorActionPreference='Stop'
Add-Type -Path (Join-Path $PSScriptRoot 'BridgeJobObject.cs')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
$exe=Join-Path $PSHOME 'powershell.exe'
$root=Join-Path ([IO.Path]::GetTempPath()) ('bridge-job-'+[guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $root)
function ArgsFor([string]$source){
 '-NoProfile -NonInteractive -EncodedCommand '+[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($source))
}
function WaitFile($path){
 $clock=[Diagnostics.Stopwatch]::StartNew()
 while(-not (Test-Path -LiteralPath $path) -and $clock.Elapsed.TotalSeconds -lt 20){Start-Sleep -Milliseconds 100}
 if(-not (Test-Path -LiteralPath $path)){throw 'Marker timeout'}
}
function OpenTracked([int]$id){
 $p=[Diagnostics.Process]::GetProcessById($id)
 [void]$p.Handle
 return $p
}
$job=$null;$outer=$null;$child=$null;$parent=$null
try{
 $job=[Dolevi.Bridge.JobProcess]::Start($exe,(ArgsFor 'exit 7'),$root)
 Check ($job.Wait(15000) -and $job.ExitCode -eq 7) 'Normal contained exit'
 $job.Dispose();$job=$null
 $job=[Dolevi.Bridge.JobProcess]::Start($exe,(ArgsFor 'Start-Sleep -Seconds 60'),$root)
 Check (-not $job.Wait(100)) 'Contained wait timeout'
 $parent=OpenTracked $job.ProcessId
 $job.Dispose();$job=$null
 Check ($parent.WaitForExit(10000)) 'Close kills running parent'
 $parent.Dispose();$parent=$null
 $marker=Join-Path $root 'child.txt'
 $source='$p=Start-Process -FilePath (Join-Path $PSHOME "powershell.exe") -ArgumentList "-NoProfile -NonInteractive -Command Start-Sleep -Seconds 60" -PassThru; [IO.File]::WriteAllText("'+$marker+'",$p.Id.ToString()); Start-Sleep -Seconds 60'
 $job=[Dolevi.Bridge.JobProcess]::Start($exe,(ArgsFor $source),$root)
 WaitFile $marker
 $child=OpenTracked ([int][IO.File]::ReadAllText($marker))
 $parent=OpenTracked $job.ProcessId
 Check (-not $child.HasExited) 'Child started inside job'
 $job.Dispose();$job=$null
 Check ($parent.WaitForExit(10000) -and $child.WaitForExit(10000)) 'Close kills parent and child'
 $child.Dispose();$child=$null;$parent.Dispose();$parent=$null
 Remove-Item -LiteralPath $marker
 $ready=Join-Path $root 'ready.txt'
 $cs=Join-Path $PSScriptRoot 'BridgeJobObject.cs'
 $innerArgs=ArgsFor $source
 $outerSource='Add-Type -Path "'+$cs+'"; $j=[Dolevi.Bridge.JobProcess]::StartRedirected("'+$exe+'","'+$innerArgs+'","'+$root+'",$false); [IO.File]::WriteAllText("'+$ready+'",$j.ProcessId.ToString()); Start-Sleep -Seconds 60'
 $outer=Start-Process -FilePath $exe -ArgumentList (ArgsFor $outerSource) -PassThru
 WaitFile $ready;WaitFile $marker
 $parent=OpenTracked ([int][IO.File]::ReadAllText($ready))
 $child=OpenTracked ([int][IO.File]::ReadAllText($marker))
 Check (-not $parent.HasExited -and -not $child.HasExited) 'Crash fixture running'
 $outer.Kill()
 Check ($outer.WaitForExit(10000)) 'Supervisor forcibly terminated'
 Check ($parent.WaitForExit(10000) -and $child.WaitForExit(10000)) 'Supervisor death kills job processes'
 Write-Host 'JOB OBJECT TESTS PASS'
}finally{
 if($job){$job.Dispose()}
 if($outer){if(-not $outer.HasExited){$outer.Kill();[void]$outer.WaitForExit(10000)};$outer.Dispose()}
 foreach($p in @($parent,$child)){if($p){if(-not $p.HasExited){$p.Kill();[void]$p.WaitForExit(10000)};$p.Dispose()}}
 Remove-Item -LiteralPath $root -Recurse -Force
}
