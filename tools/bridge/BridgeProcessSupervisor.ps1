# Windows process supervisor component. Not an authorization or sandbox boundary.
# Only trusted callers may supply executable, arguments and working directory.
function Invoke-BridgeSupervisedProcess {
 param([string]$Executable,[string]$Arguments,[string]$Root,[string]$InputText='',
 [ValidateRange(1,1800)][int]$TimeoutSeconds=180,
 [ValidateRange(1024,4194304)][int]$MaxOutputChars=1048576)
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
  $streams=@(
   @{reader=$p.StandardOutput;buffer=(New-Object 'char[]' 4096);text=(New-Object Text.StringBuilder);done=$false;task=$null},
   @{reader=$p.StandardError;buffer=(New-Object 'char[]' 4096);text=(New-Object Text.StringBuilder);done=$false;task=$null}
  )
  foreach($s in $streams){$s.task=$s.reader.ReadAsync($s.buffer,0,$s.buffer.Length)}
  # Fixed short prompts only; asynchronous input avoids blocking on a stalled reader.
  $limit=$TimeoutSeconds*1000
  if($hasInput){
  $inputTask=$p.StandardInput.WriteLineAsync($InputText)
  while(-not $inputTask.IsCompleted -and $clock.ElapsedMilliseconds -lt $limit){Start-Sleep -Milliseconds 20}
  if(-not $inputTask.IsCompleted){$r.status='TIMEOUT';return $r}
  $inputTask.GetAwaiter().GetResult()
  $p.StandardInput.Close()
  }
  while($true){
   foreach($s in $streams){
    if(-not $s.done -and $s.task.IsCompleted){
     $n=$s.task.GetAwaiter().GetResult()
     if($n -eq 0){$s.done=$true}
     else{
      if(($s.text.Length+$n) -gt $MaxOutputChars){$r.status='OUTPUT_LIMIT';return $r}
      [void]$s.text.Append($s.buffer,0,$n)
      $s.task=$s.reader.ReadAsync($s.buffer,0,$s.buffer.Length)
     }
    }
   }
   if($p.HasExited -and $streams[0].done -and $streams[1].done){break}
   if($clock.ElapsedMilliseconds -ge $limit){
    if($p.HasExited){$r.status='OUTPUT_TIMEOUT'}else{$r.status='TIMEOUT'}
    return $r
   }
   Start-Sleep -Milliseconds 10
  }
  $r.stdout=$streams[0].text.ToString()
  $r.stderr=$streams[1].text.ToString()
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
    }elseif($r.status -in @('OUTPUT_TIMEOUT','OUTPUT_LIMIT','PROCESS_ERROR')){$r.termination='UNCONFIRMED'}
   }catch{$r.termination='UNCONFIRMED'}
  }
  $p.Dispose()
 }
 return $r
}
