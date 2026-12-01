# HackerOne MCP server

A stdio MCP server that gives the agent HackerOne data while hunting and writing reports. It uses only the Python
standard library and reuses the HackerOne GraphQL client shape from
`skills/offensive-osint/scripts/h1_reference.py`.

## Tools

| Tool | Needs a key | What it returns |
| --- | :---: | --- |
| `search_disclosed_reports` | No | Disclosed Hacktivity reports for a query and/or program: title, URL, severity, CWE, bounty, votes. Use it to check for duplicates before reporting. |
| `get_program` | No | A public program's base bounty, average bounty range, resolved report count, launch date and state. |
| `get_program_scope` | No | A public program's structured scope (in-scope and out-of-scope assets, bounty eligibility, max severity, instructions) and policy text. |
| `get_report` | No | A disclosed report's write-up body plus a public-metadata whitelist, by numeric `id` or report `url` (keyless). |
| `list_my_programs` | Yes | Programs your account can see, private invitations included. |
| `get_my_program` | Yes | One program's policy and full scope as your account sees it. |
| `list_my_reports` | Yes | Your own reports and their state, optionally for one program. |

The logged-in tools appear only when `HACKERONE_API_USERNAME` and `HACKERONE_API_TOKEN` are set. They use the
read-only Hacker API; nothing in this server submits or changes anything on HackerOne. Create the token under
HackerOne **Settings → API Token**.

## Connect it

Each edition's installer wires this server for you when you pass `--with-mcp` (GeminiOsprey bundles it
into the extension automatically). To register it by hand, point your agent at the vendored server
script — `shared/mcp/hackerone/server.py` in this repo — as a stdio MCP server.

TOML-configured agents (Grok Build `~/.grok/config.toml`, Codex `~/.codex/config.toml`):

```toml
[mcp_servers.hackerone]
command = "python3"
args = ["/path/to/bughunter-raptors/shared/mcp/hackerone/server.py"]
# optional, for the logged-in tools:
env = { HACKERONE_API_USERNAME = "<your username>", HACKERONE_API_TOKEN = "<your token>" }
```

JSON-configured agents (Cursor `~/.cursor/mcp.json`, Gemini `~/.gemini/settings.json`):

```json
{
  "mcpServers": {
    "hackerone": {
      "command": "python3",
      "args": ["/path/to/bughunter-raptors/shared/mcp/hackerone/server.py"],
      "env": { "HACKERONE_API_USERNAME": "<your username>", "HACKERONE_API_TOKEN": "<your token>" }
    }
  }
}
```

Leave the `env` block out (or empty) to run with just the keyless public tools. On Windows give the full
path to `python.exe`: `python3` there is often the Microsoft Store stub, which does not run Python.

## Search syntax

`query` goes to HackerOne's own search, so `AND` / `OR` work (`oauth AND redirect_uri`). `program` adds
`team_handle:<handle>`, which HackerOne filters server-side. `sort` is `relevance` (default), `votes` or `bounty`.
Results are capped at 50 per call.
