# Windows process supervisor component. Not an authorization or sandbox boundary.
# Only trusted callers may supply executable, arguments and working directory.
function Invoke-BridgeSupervisedProcess {
 param([string]$Executable,[string]$Arguments,[string]$Root,[string]$InputText='',
 [ValidateRange(1,1800)][int]$TimeoutSeconds=180)
 $ErrorActionPreference='Stop'
 $r=@{status='PROCESS_ERROR';exitCode=$null;stdout='';stderr='';termination='NOT_REQUIRED'}
 $p=New-Object Diagnostics.Process
 $started=$false
 $clock=[Diagnostics.Stopwatch]::StartNew()
 try{
  $p.StartInfo.FileName=$Executable
  $p.StartInfo.Arguments=$Arguments
  $p.StartInfo.WorkingDirectory=$Root
  $p.StartInfo.UseShellExecute=$false
  $p.StartInfo.CreateNoWindow=$true
  $hasInput= -not [string]::IsNullOrEmpty($InputText)
  $p.StartInfo.RedirectStandardInput=$hasInput
  $p.StartInfo.RedirectStandardOutput=$true
  $p.StartInfo.RedirectStandardError=$true
  $p.StartInfo.StandardOutputEncoding=[Text.Encoding]::UTF8
  $p.StartInfo.StandardErrorEncoding=[Text.Encoding]::UTF8
  $started=$p.Start()
  if(-not $started){throw 'Start failed'}
  $out=$p.StandardOutput.ReadToEndAsync()
  $err=$p.StandardError.ReadToEndAsync()
  # Fixed short prompts only; asynchronous input avoids blocking on a stalled reader.
  $limit=$TimeoutSeconds*1000
  if($hasInput){
  $inputTask=$p.StandardInput.WriteLineAsync($InputText)
  while(-not $inputTask.IsCompleted -and $clock.ElapsedMilliseconds -lt $limit){Start-Sleep -Milliseconds 20}
  if(-not $inputTask.IsCompleted){$r.status='TIMEOUT';return $r}
  $inputTask.GetAwaiter().GetResult()
  $p.StandardInput.Close()
  }
  $remaining=[int][Math]::Max(0,($limit-$clock.ElapsedMilliseconds))
  if(-not $p.WaitForExit($remaining)){$r.status='TIMEOUT';return $r}
  while((-not $out.IsCompleted -or -not $err.IsCompleted) -and $clock.ElapsedMilliseconds -lt $limit){Start-Sleep -Milliseconds 20}
  if(-not $out.IsCompleted -or -not $err.IsCompleted){$r.status='OUTPUT_TIMEOUT';return $r}
  $r.stdout=$out.GetAwaiter().GetResult()
  $r.stderr=$err.GetAwaiter().GetResult()
  $r.exitCode=$p.ExitCode
  if($r.exitCode -eq 0){$r.status='EXITED'}else{$r.status='NONZERO_EXIT'}
 }catch{$r.status='PROCESS_ERROR'}
 finally{
  if($started){
   try{
    if(-not $p.HasExited){
     $r.termination='UNCONFIRMED'
     $killer=New-Object Diagnostics.Process
     try{
      $killer.StartInfo.FileName=Join-Path ([Environment]::SystemDirectory) 'taskkill.exe'
      $killer.StartInfo.Arguments="/PID $($p.Id) /T /F"
      $killer.StartInfo.UseShellExecute=$false
      $killer.StartInfo.CreateNoWindow=$true
      if($killer.Start()){
       if($killer.WaitForExit(5000)){
        if($killer.ExitCode -eq 0 -and $p.WaitForExit(2000)){$r.termination='TREE_KILL_REPORTED'}
       }else{$killer.Kill()}
      }
     }finally{$killer.Dispose()}
     if(-not $p.HasExited){$p.Kill();[void]$p.WaitForExit(2000)}
    }elseif($r.status -eq 'OUTPUT_TIMEOUT'){$r.termination='UNCONFIRMED'}
   }catch{$r.termination='UNCONFIRMED'}
  }
  $p.Dispose()
 }
 return $r
}
