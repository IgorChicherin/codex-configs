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

Run `& "$HOME/Work/codex-configs/bili-codex.ps1"` from the target project for a separate CLI session through the Billion Context local proxy. This exposes that session's model traffic to the proxy. The launcher prefers the Pi installation of billion-context (tested path for 0.1.219), then a global bili.cmd. Use this CLI launcher only when desktop routing is disabled to avoid two proxy layers.

Codex native memories remain under the user's existing controls. The original host had features.memories, memories.generate_memories and memories.use_memories enabled. This installer leaves those choices alone. Pi Active Memory 1.9.0 depends on Pi events. No Pi vector store, credentials or chat history are copied.

## Undo

Remove the marked block from ~/.codex/AGENTS.md and remove only newly installed skill folders under ~/.agents/skills. Use `codex plugin remove ponytail@ponytail` then `codex plugin marketplace remove ponytail` if these were added by this setup. Keep pre-existing skills.

## Pi bridge

Run install.ps1 from a permanent checkout with Node 22+ and restart Codex. Check registration with `codex mcp get pi_bridge`. Request `bridge_status` or ask Codex to use `recall` for a topic. The global instructions request recall when relevant. There is no automatic hook on every prompt.

The stdio MCP server reads ~/.pi/agent/active-memory/vectors.json (Pi Active Memory 1.9.0 JSON v1). It selects active global records and matches project IDs using the origin URL or working directory, as Pi does. Clones with the same origin share project history. The working directory is the MCP process cwd. Results enter the Codex conversation. Redaction is best effort. No writes, background capture, feedback, compaction or steering into Pi.

Default ranking uses local keyword overlap weighted by rarity. Optional semantic lookup sends the short query to OpenRouter for a paid embedding. Run `./install.ps1 -Semantic` with OPENROUTER_API_KEY available to both PowerShell and Codex. The key stays in the environment. Restart Codex. Actual searches report hybrid when OpenRouter returned a compatible vector. To disable, set PI_BRIDGE_EMBEDDINGS to "0" and remove the key from env_vars in the pi_bridge table. Only matching perplexity/pplx-embed-v1-0.6b vectors are used. Missing keys or errors leave local search available.

With billion-context 0.1.219 in the Pi npm tree, the bridge uses its proxy discovery and queries the loopback plugin API. It requires the current Codex thread ID and a matching live session before sending a search. No latest-session fallback. Search covers summaries created in the routed thread. Existing unrelated history is excluded. The bridge does not change traffic routing or compress requests itself.

Run `node --test bridge.test.mjs` for synthetic checks. To disconnect, run `codex mcp remove pi_bridge` and remove the recall guidance in ~/.codex/AGENTS.md. Rerunning the full installer restores both.

## Desktop routing

After semantic setup, run `./desktop.ps1` from this checkout in PowerShell 7. Restart Codex. This requires the existing Pi installation of billion-context 0.1.219. The setting affects Codex clients sharing this user config, including CLI. Use with ChatGPT sign-in only. Disable before switching to API key auth.

The built-in OpenAI provider uses the local reverse proxy at 127.0.0.1:18787 for the ChatGPT Codex endpoint. The third-party proxy processes model requests, authentication headers and responses. It persists session data locally under ~/.local/share/billion-context. Only use on a trusted machine. The loopback endpoint does not authenticate local processes. No OS trust store or system proxy changes. The bili MCP launcher starts a hidden local process on demand and exposes compression tools. It can remain running after closing Codex. Recent messages are protected and small ranges may be skipped. Compression depends on model tool calls.

Check with `node bili-desktop.mjs --check` and `node test-proxy.mjs`. The latter runs a real compression and retrieval test against a temporary synthetic local upstream and creates a test thread. Ask for acp_status inside a new chat. Tool approval may be required.

**Rollback** with `pwsh -File "$HOME/Work/codex-configs/desktop.ps1" -Disable` and restart Codex. This removes the managed model route, bili tool registration and bridge pin, preserving semantic lookup. It leaves local session data and any currently running server intact. If the route is unavailable, run this command from a separate PowerShell window. Config backups are in ~/.codex/backups/desktop-*.

## Fleet agents

Full installation copies the five personal profiles from `agents/` to `~/.codex/agents/`. Same-name files with different contents are backed up under `~/.codex/backups/codex-configs-*`. The custom worker takes precedence over the built-in worker. Agent instructions ask all roles except worker to stay read-only. They share the parent sandbox and permissions.

| Role | Model | Assignment |
| --- | --- | --- |
| researcher | gpt-5.6-luna | Trace code and gather evidence |
| worker | gpt-5.6-sol | Implement and test |
| reviewer | gpt-5.6-sol | Review changes and risks |
| planner | gpt-5.6-sol | Plan implementation |
| oracle | gpt-6-astra | Assess technical tradeoffs |

Model IDs match `pi-configs/pi/.pi/acp.json` without Pi's provider prefix. Example request in a fresh thread: “Use the researcher agent to trace the request path, then have the reviewer check failure handling.” Codex handles delegation. Pi's /acp-fleet UI is separate.

Run `python verify.py` with Python 3.11+ to compare installed profiles and, if present, the sibling Pi configuration. To undo, remove only these five personal profiles and restore any previous files from backup.
