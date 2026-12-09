# Pure validation only. Caller supplies trusted remote observations, not authorization.
function Get-BridgeTaskIdentity {
 param([int]$Issue,[string]$Repository,[string]$Author,[string]$State,[string]$Body,[string]$CurrentBase)
 if($Issue -le 0 -or $Repository -cne 'noeht-code/dolevi-konsult' -or $Author -cne 'noeht-code' -or $State -cne 'OPEN'){throw 'TASK_IDENTITY_REJECTED'}
 if($CurrentBase -cnotmatch '\A[a-f0-9]{40}\z'){throw 'BASE_INVALID'}
 if([string]::IsNullOrEmpty($Body) -or $Body.Length -gt 4096){throw 'BODY_SIZE_REJECTED'}
 # Deliberately restricted JSON subset: flat object, ASCII string keys/values,
 # no escapes, no arrays, no numbers, no comments, JSON whitespace only.
 $grammar='\A[ \t\r\n]*\{[ \t\r\n]*"([A-Za-z][A-Za-z0-9]*)"[ \t\r\n]*:[ \t\r\n]*"([A-Za-z0-9 ._/-]+)"(?:[ \t\r\n]*,[ \t\r\n]*"([A-Za-z][A-Za-z0-9]*)"[ \t\r\n]*:[ \t\r\n]*"([A-Za-z0-9 ._/-]+)")*[ \t\r\n]*\}[ \t\r\n]*\z'
 if(-not [regex]::IsMatch($Body,$grammar)){throw 'TASK_GRAMMAR_REJECTED'}
 $fields=@{}
 foreach($m in [regex]::Matches($Body,'"([A-Za-z][A-Za-z0-9]*)"[ \t\r\n]*:[ \t\r\n]*"([A-Za-z0-9 ._/-]+)"')){
  $key=$m.Groups[1].Value
  if($key -cnotin @('schema','taskId','mode','base','scope','fileContent')){throw 'TASK_FIELD_REJECTED'}
  if($fields.ContainsKey($key)){throw 'TASK_DUPLICATE_FIELD'}
  $fields.Add($key,$m.Groups[2].Value)
 }
 if($fields.Count -ne 6 -or $fields.schema -cne 'dolevi-task-2' -or $fields.taskId -cne "BRIDGE-$Issue" -or $fields.mode -cnotin @('v060-fixture','v060-fixture-injected') -or $fields.scope -cne 'bridge-pr-smoke.txt' -or $fields.fileContent -cne 'DOLEVI BRIDGE PR TEST'){throw 'TASK_CONTRACT_REJECTED'}
 if($fields.base -cnotmatch '\A[a-f0-9]{40}\z' -or $fields.base -cne $CurrentBase){throw 'TASK_BASE_REJECTED'}
 $sha=[Security.Cryptography.SHA256]::Create()
 try{$hash=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Body))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
 return @{schema='dolevi-task-identity-2';issue=$Issue;repository=$Repository;taskId=$fields.taskId;mode=$fields.mode;base=$fields.base;scope=$fields.scope;taskHash=$hash}
}
