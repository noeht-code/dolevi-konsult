$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCodexAdapter.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
$initial=Get-BridgeCodexPrompt Initial
$correction=Get-BridgeCodexPrompt Correction
Check ($initial.Contains('create only bridge-pr-smoke.txt')) 'Initial fixed prompt'
Check ($correction.Contains('correct only the existing bridge-pr-smoke.txt')) 'Correction fixed prompt'
Check ($initial -cne $correction) 'Distinct prompts'
Check ($initial.Contains('No shell commands') -and $correction.Contains('No shell commands')) 'Fixed restrictions'
$msg='{"type":"item.completed","item":{"type":"agent_message","text":"BRIDGE PR PASS"}}'
$end='{"type":"turn.completed"}'
Check (Test-BridgeCodexEvents @($msg,$end) 0) 'Valid event stream'
Check (-not (Test-BridgeCodexEvents @($msg,$end) 1)) 'Nonzero exit'
Check (-not (Test-BridgeCodexEvents @() 0)) 'Empty stream'
Check (-not (Test-BridgeCodexEvents @('not json',$msg,$end) 0)) 'Malformed JSON'
Check (-not (Test-BridgeCodexEvents @($msg) 0)) 'Missing completion'
Check (-not (Test-BridgeCodexEvents @($msg,$end,$end) 0)) 'Duplicate completion'
Check (-not (Test-BridgeCodexEvents @($msg,'{"type":"error"}',$end) 0)) 'Error event'
Check (-not (Test-BridgeCodexEvents @($msg,'{"type":"turn.failed"}',$end) 0)) 'Failed event'
Check (-not (Test-BridgeCodexEvents @($end) 0)) 'Missing message'
Check (-not (Test-BridgeCodexEvents @($msg.Replace('BRIDGE PR PASS','OTHER'),$end) 0)) 'Wrong message'
Check (-not (Test-BridgeCodexEvents @($end,$msg) 0)) 'Completion not final'
Check ((Get-BridgeCodexPrompt initial) -ceq $initial) 'Case insensitive initial phase'
$good=@{status='EXITED';exitCode=0;termination='NOT_REQUIRED';stdout=($msg+"`r`n"+$end+"`r`n")}
Check (Test-BridgeCodexProcessResult $good) 'Supervised protocol success'
foreach($status in @('TIMEOUT','OUTPUT_TIMEOUT','OUTPUT_LIMIT','PROCESS_ERROR','NONZERO_EXIT','DESCENDANTS_ACTIVE','CLEANUP_BLOCKED')){
 $bad=$good.Clone();$bad.status=$status
 Check (-not (Test-BridgeCodexProcessResult $bad)) "Reject $status despite valid protocol"
}
$bad=$good.Clone();$bad.termination='UNCONFIRMED'
Check (-not (Test-BridgeCodexProcessResult $bad)) 'Reject unconfirmed termination'
$bad=$good.Clone();$bad.exitCode=$null
Check (-not (Test-BridgeCodexProcessResult $bad)) 'Reject missing exit code'
$bad=$good.Clone();$bad.stdout='bad json'
Check (-not (Test-BridgeCodexProcessResult $bad)) 'Reject malformed supervised output'
Write-Host 'CODEX ADAPTER TESTS PASS'
