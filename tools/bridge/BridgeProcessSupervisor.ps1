# Windows process supervisor component. Not an authorization or sandbox boundary.
# Only trusted callers may supply executable, arguments and working directory.
function Invoke-BridgeSupervisedProcess {
 param([string]$Executable,[string]$Arguments,[string]$Root,[string]$InputText='',
 [ValidateRange(1,1800)][int]$TimeoutSeconds=180,
 [ValidateRange(1024,4194304)][int]$MaxOutputChars=1048576)
 $ErrorActionPreference='Stop'
 $r=@{status='PROCESS_ERROR';exitCode=$null;stdout='';stderr='';termination='NOT_REQUIRED'}
 $p=$null
 $started=$false
 $clock=[Diagnostics.Stopwatch]::StartNew()
 try{
  if(-not ('Dolevi.Bridge.JobProcess' -as [type])){Add-Type -Path (Join-Path $PSScriptRoot 'BridgeJobObject.cs')}
  $hasInput= -not [string]::IsNullOrEmpty($InputText)
  if($InputText.Length -gt 4096){throw 'Input limit'}
  $p=[Dolevi.Bridge.JobProcess]::StartRedirected($Executable,$Arguments,$Root,$hasInput)
  $started=$true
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
   if($p.Wait(0) -and $streams[0].done -and $streams[1].done){break}
   if($clock.ElapsedMilliseconds -ge $limit){
    if($p.Wait(0)){$r.status='OUTPUT_TIMEOUT'}else{$r.status='TIMEOUT'}
    return $r
   }
   Start-Sleep -Milliseconds 10
  }
  if($p.ActiveProcesses -ne 0){$r.status='DESCENDANTS_ACTIVE';return $r}
  $r.stdout=$streams[0].text.ToString()
  $r.stderr=$streams[1].text.ToString()
  $r.exitCode=$p.ExitCode
  if($r.exitCode -eq 0){$r.status='EXITED'}else{$r.status='NONZERO_EXIT'}
 }catch{$r.status='PROCESS_ERROR'}
 finally{
  if($started){
   try{
    if($r.status -notin @('EXITED','NONZERO_EXIT')){
     $r.termination='UNCONFIRMED'
     if($p.StopJob(5000)){$r.termination='JOB_EMPTY_CONFIRMED'}
    }
   }catch{$r.termination='UNCONFIRMED'}
   try{$p.Dispose()}catch{$r.termination='UNCONFIRMED';$r.status='PROCESS_ERROR'}
  }
 }
 return $r
}
