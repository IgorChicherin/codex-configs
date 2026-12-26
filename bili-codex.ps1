$ErrorActionPreference = 'Stop'
$entry = Join-Path $HOME '.pi/agent/npm/node_modules/billion-context/dist/index.js'
if (Test-Path -LiteralPath $entry) { node $entry codex @args }
elseif (Get-Command bili.cmd -ErrorAction SilentlyContinue) { bili.cmd codex @args }
else {throw 'Install billion-context first with npm install -g billion-context@0.1.219'}
exit $LASTEXITCODE
