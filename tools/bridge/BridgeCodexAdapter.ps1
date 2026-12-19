. (Join-Path $PSScriptRoot 'BridgeExecutableIdentity.ps1')
# Supervised adapter. Not a standalone authorized runner.
. (Join-Path $PSScriptRoot 'BridgeProcessSupervisor.ps1')
function Get-BridgeCodexPrompt {
 param([ValidateSet('Initial','Correction')][string]$Phase)
 if($Phase -eq 'Initial'){return 'Use apply_patch to create only bridge-pr-smoke.txt containing exactly DOLEVI BRIDGE PR TEST (optional final newline). No shell commands, other edits, commits, pushes, credentials or network. Return BRIDGE PR PASS on success.'}
 return 'Use apply_patch to correct only the existing bridge-pr-smoke.txt to contain exactly DOLEVI BRIDGE PR TEST (optional final newline). No shell commands, other edits, commits, pushes, credentials or network. Return BRIDGE PR PASS on success.'
}
function Test-BridgeCodexEvents {
 param([string[]]$Events,[int]$ExitCode)
 if($ExitCode -ne 0){return $false}
 try{
  $parsed=@($Events|ForEach-Object {ConvertFrom-Json -InputObject $_ -ErrorAction Stop})
  if($parsed.Count -eq 0){return $false}
  foreach($event in $parsed){if($null -eq $event -or $event.type -isnot [string] -or $event.type -match 'failed|error'){return $false}}
  $messages=@($parsed|Where-Object {$_.type -ceq 'item.completed' -and $_.item.type -ceq 'agent_message'})
  if($messages.Count -lt 1 -or $messages[-1].item.text -isnot [string] -or $messages[-1].item.text.Trim() -cne 'BRIDGE PR PASS'){return $false}
  if(@($parsed|Where-Object {$_.type -ceq 'turn.completed'}).Count -ne 1 -or $parsed[-1].type -cne 'turn.completed'){return $false}
  return $true
 }catch{return $false}
}
function Test-BridgeCodexProcessResult {
 param($Result)
 if($null -eq $Result -or $Result.status -cne 'EXITED' -or $null -eq $Result.exitCode -or $Result.exitCode -ne 0 -or $Result.termination -cne 'NOT_REQUIRED' -or $Result.stdout -isnot [string]){return $false}
 $lines=@($Result.stdout -split '\r?\n')
 if($lines.Count -gt 0 -and $lines[-1] -ceq ''){if($lines.Count -eq 1){return $false};$lines=@($lines[0..($lines.Count-2)])}
 return (Test-BridgeCodexEvents $lines $Result.exitCode)
}
function Invoke-BridgeCodexAdapter {
 param([string]$Root,[ValidateSet('Initial','Correction')][string]$Phase)
 # Future trusted runner must establish authorization, disposable workspace,
 # exclusive lock, base and scope checks before calling. No publication here.
 $ErrorActionPreference='Stop'
 $dir=Get-Item -LiteralPath $Root -Force
 if(-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid workspace'}
 $prompt=Get-BridgeCodexPrompt $Phase
 # Require native executable; do not silently fall back to shell shims.
 $cmd=Get-BridgeBoundExecutable 'codex.exe'
 $arguments='exec --sandbox workspace-write --ignore-user-config --ephemeral -c "windows.sandbox=\"elevated\"" --json -'
 $result=Invoke-BridgeSupervisedProcess $cmd $arguments $dir.FullName $prompt
 if(-not (Test-BridgeCodexProcessResult $result)){throw 'Supervised Codex execution rejected'}
 # This indicates protocol success only, not a passing independent test.
 return 'CODEX_PROTOCOL_PASS'
}
