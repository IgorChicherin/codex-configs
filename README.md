# Codex configuration for Windows

Run `pwsh -File .\install.ps1` from this checkout with Node, Git, and Codex CLI on PATH. Restart Codex Desktop and start a fresh chat. Review Ponytail hooks in CLI `/hooks` before trusting them. The installer does not grant hook trust.

The installer adds the official DietrichGebert/ponytail marketplace and plugin if missing. It installs missing Matt Pocock and Lucas Meijer skills through npx. These downloads follow upstream. Existing dependencies are reused. The bundled Caveman skill comes from v2nic/pi-caveman (MIT). Defaults are maintained inside a marked block in ~/.codex/AGENTS.md. Existing conflicting skill files stop installation. Changed configuration files are backed up under ~/.codex/backups/.

## Use

- `$grilll idea`, `$grill-with-me idea` or `$grilling idea` for an interview
- `$grill-with-docs idea` for an interview with glossary and architecture decisions
- `$lplan task` for planning
- `$caveman ultra` for terse answers, or ask for normal prose to turn it off
- `$ponytail:ponytail` for minimal changes

Use dollar mentions in the composer. Slash aliases only work when the client passes them through as text.

## Context and memory

Run `& "$HOME/Work/codex-configs/bili-codex.ps1"` from the target project for a separate CLI session through the Billion Context local proxy. This exposes that session's model traffic to the proxy. The launcher prefers the Pi installation of billion-context (tested path for 0.1.219), then a global bili.cmd. Desktop traffic remains unchanged.

Codex native memories remain under the user's existing controls. The original host had features.memories, memories.generate_memories and memories.use_memories enabled. This installer leaves those choices alone. Pi Active Memory 1.9.0 depends on Pi events. No Pi vector store, credentials or chat history are copied.

## Undo

Remove the marked block from ~/.codex/AGENTS.md and remove only newly installed skill folders under ~/.agents/skills. Use `codex plugin remove ponytail@ponytail` then `codex plugin marketplace remove ponytail` if these were added by this setup. Keep pre-existing skills.
