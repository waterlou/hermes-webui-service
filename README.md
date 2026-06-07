# Hermes WebUI — macOS Launchd Service

Install [Hermes WebUI](https://github.com/nesquena/hermes-webui) as a persistent background service on macOS using `launchd`.

The service runs `bootstrap.py` with `--no-browser --foreground` and auto-restarts if it crashes. Logs are written to `~/.hermes/logs/`.

---

## Hermes Ecosystem

This service is one piece of the Hermes ecosystem on macOS:

- **[Hermes Agent](https://github.com/NousResearch/hermes-agent)** — A self-hosted AI agent that runs on your server. It retains context across sessions, runs scheduled jobs, integrates with 10+ messaging platforms, and supports multiple LLM providers (OpenAI, Anthropic, Google, DeepSeek, etc.). Everything else depends on it.

- **Hermes Gateway** — Ships with Hermes Agent. A background process that connects the agent to messaging platforms (Telegram, Discord, Slack, WhatsApp, iMessage, etc.) and runs the cron scheduler. Install it as a launchd service with `hermes gateway install` after the agent is set up.

- **[Hermes WebUI](https://github.com/nesquena/hermes-webui)** — A lightweight, dark-themed web interface for Hermes Agent. Three-panel layout (sessions, chat, workspace), no build step, no framework — just Python and vanilla JS. Provides nearly 1:1 parity with the Hermes CLI from a browser. This service keeps it running in the background at `http://localhost:8787`.

- **[Hermes Swift Mac](https://github.com/hermes-webui/hermes-swift-mac)** — A native macOS desktop app (Swift + WKWebView, no Electron) that wraps Hermes WebUI in its own window. Supports SSH tunnel mode for connecting to remote servers and local mode for `localhost`. This service provides the backend that the Mac app connects to.

## Fresh Install (from scratch)

Set up everything — Hermes Agent, the Gateway, Hermes WebUI, the launchd service, and the Mac app — in one go:

```bash
# 1. Install Hermes Agent (official installer)
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash

# 2. Run the interactive setup wizard — configure LLM providers, etc.
hermes setup

# 3. Install Hermes Gateway as a launchd service (background daemon)
hermes gateway install
hermes gateway start

# 4. Clone Hermes WebUI and this service repo
git clone https://github.com/nesquena/hermes-webui.git ~/.hermes/hermes-webui
git clone https://github.com/waterlou/hermes-webui-service.git ~/.hermes/hermes-webui-service

# 5. Install and start the WebUI launchd service
~/.hermes/hermes-webui-service/hermes-webui-service.sh install

# 6. (Optional) Configure messaging platforms interactively
hermes gateway setup

# 7. Install the Hermes Mac app — download from:
#    https://github.com/hermes-webui/hermes-swift-mac/releases
#    Open the DMG, drag "Hermes Agent" to /Applications, launch it.
#    It connects to http://localhost:8787 by default — no config needed.
```

After step 5, the WebUI is available at `http://localhost:8787`. Open it in a browser to complete the first-run onboarding wizard if needed. After that, the Mac app connects automatically.

## Requirements

- macOS
- [Hermes Agent](https://github.com/NousResearch/hermes-agent) installed with a Python venv at `~/.hermes/hermes-agent/venv/`
- [Hermes WebUI](https://github.com/nesquena/hermes-webui) cloned to one of:
  - `~/.hermes/hermes-webui` (default)
  - `~/hermes-webui`
  - `~/hermes-webui-public` (as used by [Hermes Swift Mac](https://github.com/hermes-webui/hermes-swift-mac) setup guide)
  - or set `HERMES_WEBUI_DIR` to any path
- This repo cloned to `~/.hermes/hermes-webui-service`
- Node.js on `PATH` (optional, for frontend assets)

## Usage

```bash
~/.hermes/hermes-webui-service/hermes-webui-service.sh install
~/.hermes/hermes-webui-service/hermes-webui-service.sh status
~/.hermes/hermes-webui-service/hermes-webui-service.sh uninstall
```

| Command     | Description                                |
|-------------|--------------------------------------------|
| `install`   | Create and load the launchd service        |
| `uninstall` | Unload and remove the service plist        |
| `status`    | Show whether the service is loaded         |
| `help`      | Print usage information                    |

## Configuration

| Variable            | Default          | Description                          |
|---------------------|------------------|--------------------------------------|
| `HERMES_HOME`       | `~/.hermes`      | Base directory for Hermes state      |
| `HERMES_WEBUI_DIR`  | auto-detected    | Path to hermes-webui checkout        |
| `HERMES_WEBUI_HOST` | `127.0.0.1`      | Bind address                         |
| `HERMES_WEBUI_PORT` | `8787`           | Bind port                            |

```bash
HERMES_WEBUI_PORT=9000 HERMES_WEBUI_DIR=/path/to/hermes-webui ~/.hermes/hermes-webui-service/hermes-webui-service.sh install
```

## Logs

- stdout: `~/.hermes/logs/webui.log`
- stderr: `~/.hermes/logs/webui.error.log`
