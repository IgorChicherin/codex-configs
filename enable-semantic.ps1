#Requires -Version 7.0
$ErrorActionPreference='Stop'
$config=Join-Path $HOME '.codex/config.toml'
$text=[IO.File]::ReadAllText($config)
$header='[mcp_servers.pi_bridge]'
if (!$text.Contains($header)) {throw 'Install pi_bridge first'}
$entry=codex mcp get pi_bridge --json | ConvertFrom-Json
if ($LASTEXITCODE -or !$entry.enabled -or $entry.transport.args[0] -ne (Join-Path $PSScriptRoot 'bridge.mjs')) {throw 'Unexpected MCP registration'}
if ($entry.transport.env.PI_BRIDGE_EMBEDDINGS -eq '1' -and 'OPENROUTER_API_KEY' -in $entry.transport.env_vars) {return}
if ($entry.transport.env.PSObject.Properties.Name -or $entry.transport.env_vars) {throw 'Merge existing MCP environment settings manually'}
if (!$env:OPENROUTER_API_KEY) {throw 'Set OPENROUTER_API_KEY in the environment first'}
$backup=Join-Path $HOME ('.codex/backups/semantic-'+(Get-Date -Format yyyyMMdd-HHmmssfff))
New-Item -ItemType Directory $backup | Out-Null
Copy-Item $config $backup
$lines=@($header,'env_vars = ["OPENROUTER_API_KEY"]','env = { PI_BRIDGE_EMBEDDINGS = "1" }') -join "`n"
[IO.File]::WriteAllText($config,$text.Replace($header,$lines))
try {
    $result=codex mcp get pi_bridge --json | ConvertFrom-Json
    if ($LASTEXITCODE -or $result.transport.env.PI_BRIDGE_EMBEDDINGS -ne '1' -or 'OPENROUTER_API_KEY' -notin $result.transport.env_vars) {throw 'MCP environment verification failed'}
} catch {
    [IO.File]::WriteAllText($config,$text)
    throw
}
Write-Output "Semantic search configured. Backup $backup"
