#!/usr/bin/env bash
set -euo pipefail

PLIST_LABEL="ai.hermes.webui"
PLIST_PATH="${HOME}/Library/LaunchAgents/${PLIST_LABEL}.plist"
HERMES_HOME="${HERMES_HOME:-${HOME}/.hermes}"

usage() {
  cat <<EOF
Usage: $(basename "$0") <command>

Commands:
  install     Install and load the hermes-webui launchd service
  uninstall   Unload and remove the launchd service
  status      Show whether the service is loaded

Environment variables:
  HERMES_HOME         Base directory for Hermes state (default: ~/.hermes)
  HERMES_WEBUI_DIR    Path to hermes-webui checkout (auto-detected)
  HERMES_WEBUI_HOST   Bind address (default: 127.0.0.1)
  HERMES_WEBUI_PORT   Bind port (default: 8787)
EOF
}

find_webui_dir() {
  local candidates=(
    "${HERMES_WEBUI_DIR:-}"
    "${HERMES_HOME}/hermes-webui"
    "${HOME}/hermes-webui"
    "${HOME}/hermes-webui-public"
  )
  for dir in "${candidates[@]}"; do
    if [[ -n "${dir}" && -f "${dir}/bootstrap.py" ]]; then
      printf '%s\n' "${dir}"
      return 0
    fi
  done
  echo "[ERR] Could not find hermes-webui directory. Set HERMES_WEBUI_DIR or clone to ${HERMES_HOME}/hermes-webui." >&2
  return 1
}

find_python() {
  local venv_python="${HERMES_HOME}/hermes-agent/venv/bin/python3"
  if [[ -x "${venv_python}" ]]; then
    printf '%s\n' "${venv_python}"
    return 0
  fi
  venv_python="${HERMES_HOME}/hermes-agent/venv/bin/python"
  if [[ -x "${venv_python}" ]]; then
    printf '%s\n' "${venv_python}"
    return 0
  fi
  echo "[ERR] Could not find hermes-agent Python venv at ${HERMES_HOME}/hermes-agent/venv/" >&2
  return 1
}

find_node_bin() {
  local node_path
  node_path="$(command -v node 2>/dev/null || true)"
  if [[ -n "${node_path}" ]]; then
    dirname "${node_path}"
  else
    echo ""
  fi
}

install_cmd() {
  local webui_dir python_exe node_bin_dir
  webui_dir="$(find_webui_dir)"
  python_exe="$(find_python)"
  node_bin_dir="$(find_node_bin)"

  mkdir -p "${HERMES_HOME}/logs" "${HOME}/Library/LaunchAgents"

  local host="${HERMES_WEBUI_HOST:-127.0.0.1}"
  local port="${HERMES_WEBUI_PORT:-8787}"

  local path_components
  path_components="${HERMES_HOME}/hermes-agent/venv/bin"
  if [[ -d "${HERMES_HOME}/hermes-agent/node_modules/.bin" ]]; then
    path_components="${path_components}:${HERMES_HOME}/hermes-agent/node_modules/.bin"
  fi
  if [[ -n "${node_bin_dir}" ]]; then
    path_components="${path_components}:${node_bin_dir}"
  fi
  path_components="${path_components}:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

  cat > "${PLIST_PATH}" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_LABEL}</string>

    <key>ProgramArguments</key>
    <array>
        <string>${python_exe}</string>
        <string>${webui_dir}/bootstrap.py</string>
        <string>--no-browser</string>
        <string>--foreground</string>
        <string>--host</string>
        <string>${host}</string>
        <string>${port}</string>
    </array>

    <key>WorkingDirectory</key>
    <string>${webui_dir}</string>

    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>${path_components}</string>
        <key>VIRTUAL_ENV</key>
        <string>${HERMES_HOME}/hermes-agent/venv</string>
        <key>HERMES_HOME</key>
        <string>${HERMES_HOME}</string>
    </dict>

    <key>RunAtLoad</key>
    <true/>

    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>

    <key>StandardOutPath</key>
    <string>${HERMES_HOME}/logs/webui.log</string>
    <key>StandardErrorPath</key>
    <string>${HERMES_HOME}/logs/webui.error.log</string>
</dict>
</plist>
PLIST

  launchctl bootout "gui/$(id -u)" "${PLIST_PATH}" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "${PLIST_PATH}"

  echo "✓ Installed ${PLIST_LABEL} from ${PLIST_PATH}"
  echo "  Logs: ${HERMES_HOME}/logs/webui.log"
}

uninstall_cmd() {
  if [[ -f "${PLIST_PATH}" ]]; then
    launchctl bootout "gui/$(id -u)" "${PLIST_PATH}" 2>/dev/null || true
    rm -f "${PLIST_PATH}"
    echo "✓ Uninstalled ${PLIST_LABEL}"
  else
    echo "No plist found at ${PLIST_PATH}"
  fi
}

status_cmd() {
  local list_output
  list_output=$(launchctl print "gui/$(id -u)" 2>&1) || true
  if [[ "${list_output}" == *"${PLIST_LABEL}"* ]]; then
    echo "● ${PLIST_LABEL} — loaded"
    launchctl print "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
  elif [[ -f "${PLIST_PATH}" ]]; then
    echo "○ ${PLIST_LABEL} — plist exists but not loaded"
  else
    echo "○ ${PLIST_LABEL} — not installed"
  fi
}

cmd="${1:-}"
case "${cmd}" in
  install)   install_cmd ;;
  uninstall) uninstall_cmd ;;
  status)    status_cmd ;;
  -h|--help|help|"") usage ;;
  *) echo "[ERR] Unknown command: ${cmd}"; usage >&2; exit 2 ;;
esac
