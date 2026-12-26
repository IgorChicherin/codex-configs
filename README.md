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

## Pi bridge

Run install.ps1 from a permanent checkout with Node 22+ and restart Codex. Check registration with `codex mcp get pi_bridge`. Request `bridge_status` or ask Codex to use `recall` for a topic. The global instructions request recall when relevant. There is no automatic hook on every prompt.

The stdio MCP server reads ~/.pi/agent/active-memory/vectors.json (Pi Active Memory 1.9.0 JSON v1). It selects active global records and matches project IDs using the origin URL or working directory, as Pi does. Clones with the same origin share project history. The working directory is the MCP process cwd. Results enter the Codex conversation. Redaction is best effort. No writes, background capture, feedback, compaction or steering into Pi.

Default ranking uses local keyword overlap weighted by rarity. Optional semantic lookup sends the short query to OpenRouter for a paid embedding. To opt in, set `env = { PI_BRIDGE_EMBEDDINGS = "1" }` and `env_vars = ["OPENROUTER_API_KEY"]` inside the existing [mcp_servers.pi_bridge] table and restart. Only matching perplexity/pplx-embed-v1-0.6b vectors are used. Missing keys or errors leave local search available.

With billion-context 0.1.219 in the Pi npm tree, the bridge uses its proxy discovery and queries the loopback plugin API. It requires the current Codex thread ID and a matching live session before sending a search. No latest-session fallback. Start a routed CLI session with bili-codex.ps1 to populate that history. Desktop-only threads normally have no Bili history. The bridge does not change traffic routing or compress requests itself.

Run `node --test bridge.test.mjs` for synthetic checks. To disconnect, run `codex mcp remove pi_bridge` and remove the recall guidance in ~/.codex/AGENTS.md. Rerunning the full installer restores both.
