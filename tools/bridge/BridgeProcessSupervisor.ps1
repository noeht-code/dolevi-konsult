# Windows process supervisor component. Not an authorization or sandbox boundary.
# Only trusted callers may supply executable, arguments and working directory.
if(-not (Get-Variable BridgePipeCleanupBlocked -Scope Script -ErrorAction SilentlyContinue)){$script:BridgePipeCleanupBlocked=$false}
function Invoke-BridgeSupervisedProcess {
 param([string]$Executable,[string]$Arguments,[string]$Root,[string]$InputText='',
 [ValidateRange(1,1800)][int]$TimeoutSeconds=180,
 [ValidateRange(1024,4194304)][int]$MaxOutputChars=1048576)
 $ErrorActionPreference='Stop'
 $r=@{status='PROCESS_ERROR';exitCode=$null;stdout='';stderr='';termination='NOT_REQUIRED'}
 if($script:BridgePipeCleanupBlocked){$r.status='CLEANUP_BLOCKED';$r.termination='UNCONFIRMED';return $r}
 $inputTask=$null
 $streams=@()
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
  # Drain output concurrently with input, including input close.
  $limit=$TimeoutSeconds*1000
  if($hasInput){$inputTask=$p.SendInput($InputText)}
  while($true){
   if($null -ne $inputTask -and $inputTask.IsCompleted){$inputTask.GetAwaiter().GetResult()}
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
   if($p.Wait(0) -and $streams[0].done -and $streams[1].done -and ($null -eq $inputTask -or $inputTask.IsCompleted)){break}
   if($clock.ElapsedMilliseconds -ge $limit){
    if($p.Wait(0)){$r.status='OUTPUT_TIMEOUT'}else{$r.status='TIMEOUT'}
    return $r
   }
   Start-Sleep -Milliseconds 10
  }
  # Process exit and job accounting need not become observable simultaneously.
  # Never accept a job emptied by forced termination as successful.
  $settleDeadline=[Math]::Min([long]$limit,($clock.ElapsedMilliseconds+1000))
  $r.activeProcesses=$p.ActiveProcesses
  $r.initialActiveProcesses=$r.activeProcesses
  while($r.activeProcesses -ne 0 -and $clock.ElapsedMilliseconds -lt $settleDeadline){
   Start-Sleep -Milliseconds 10
   $r.activeProcesses=$p.ActiveProcesses
  }
  if($r.activeProcesses -ne 0){$r.status='DESCENDANTS_ACTIVE';return $r}
  if($clock.ElapsedMilliseconds -ge $limit){$r.status='TIMEOUT';return $r}
  $r.stdout=$streams[0].text.ToString()
  $r.stderr=$streams[1].text.ToString()
  $r.exitCode=$p.ExitCode
  if($r.exitCode -eq 0){$r.status='EXITED'}else{$r.status='NONZERO_EXIT'}
 }catch{$r.status='PROCESS_ERROR';$r.errorType=$_.Exception.GetType().FullName;$r.errorHResult=$_.Exception.HResult}
 finally{
  if($started){
   try{
    if($r.status -notin @('EXITED','NONZERO_EXIT')){
     $r.termination='UNCONFIRMED'
     if($p.StopJob(5000)){$r.termination='JOB_EMPTY_CONFIRMED'}
    }
   }catch{$r.termination='UNCONFIRMED'}
   try{
    $pending=@($inputTask)+@($streams|ForEach-Object {$_.task})
    $release=$p.ReleaseAsync([System.Threading.Tasks.Task[]]$pending)
    if(-not $release.Wait(5000)){throw 'Pipe cleanup deadline exceeded'}
    if($r.termination -eq 'UNCONFIRMED'){throw 'Job termination unconfirmed'}
   }catch{
    $script:BridgePipeCleanupBlocked=$true
    $r.termination='UNCONFIRMED';$r.status='CLEANUP_BLOCKED'
    $r.stdout='';$r.stderr='';$r.exitCode=$null
   }
  }
 }
 return $r
}
