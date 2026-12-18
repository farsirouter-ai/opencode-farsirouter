#!/bin/sh
# FarsiRouter for OpenCode: installer for macOS and Linux (MIT License)
# Source: https://github.com/farsirouter-ai/opencode-farsirouter
#
#   curl -fsSL https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/install.sh | sh
#
# Puts one file, farsirouter.js, in OpenCode's global plugins folder
# (~/.config/opencode/plugins). The plugin adds FarsiRouter as a provider and
# reads the model list from the FarsiRouter API, so new models show up by
# themselves. Needs OpenCode 2 or newer (app or CLI). Nothing else is changed.
#
# The API key, if given, is checked and left next to the plugin; OpenCode moves
# it into its own key store the next time it starts and deletes the file.
# Without a key, connect it in OpenCode: /connect -> FarsiRouter.
#
# Options (environment variables):
#   FARSIROUTER_API_KEY   use this key instead of asking (sk-fr-...)
#   FARSIROUTER_PLUGIN_URL  where to download the plugin (default: this repository)
#   XDG_CONFIG_HOME       config folder     (default ~/.config)
#
# Remove: delete ~/.config/opencode/plugins/farsirouter.js

set -eu

SITE="https://farsirouter.ir"
PLUGIN_URL="${FARSIROUTER_PLUGIN_URL:-https://raw.githubusercontent.com/farsirouter-ai/opencode-farsirouter/main/farsirouter.js}"
API="${FARSIROUTER_API_BASE:-https://api.farsirouter.ir/v1}"
DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/plugins"

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

fetch() { # url file
  if command -v curl >/dev/null 2>&1; then curl -fsSL --connect-timeout 15 --max-time 60 "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then wget -q -T 60 -O "$2" "$1"
  else die "curl or wget is required"; fi
}

# 200: key accepted; 401/403: rejected; anything else: could not check.
check_key() {
  command -v curl >/dev/null 2>&1 || { echo 000; return; }
  curl -sS -o /dev/null -w '%{http_code}' --connect-timeout 10 --max-time 30 \
    -H "Authorization: Bearer $1" "$API/cli/kilo" 2>/dev/null || echo 000
}

say "Installing FarsiRouter for OpenCode..."
mkdir -p "$DIR"
tmp="$DIR/.farsirouter.js.download"
trap 'rm -f "$tmp"' EXIT
fetch "$PLUGIN_URL" "$tmp" || die "could not download $PLUGIN_URL"
grep -q 'id: "farsirouter"' "$tmp" || die "the downloaded file is not the FarsiRouter plugin"
mv "$tmp" "$DIR/farsirouter.js"
say "Plugin saved: $DIR/farsirouter.js"

key="$(printf '%s' "${1:-${FARSIROUTER_API_KEY:-}}" | tr -d '[:space:]')"
if [ -z "$key" ] && { : </dev/tty; } 2>/dev/null; then
  printf 'Paste your FarsiRouter API key (sk-fr-...), or press Enter to skip: ' >/dev/tty
  stty -echo </dev/tty 2>/dev/null || true
  IFS= read -r key </dev/tty || key=""
  stty echo </dev/tty 2>/dev/null || true
  printf '\n' >/dev/tty
  key="$(printf '%s' "$key" | tr -d '[:space:]')"
fi

if [ -n "$key" ]; then
  case "$key" in sk-fr-*) ;; *) die "that does not look like a FarsiRouter key (sk-fr-...)" ;; esac
  case "$(check_key "$key")" in
    401 | 403) die "the API key was rejected; create one at $SITE/keys" ;;
    200) ;;
    *) say "Could not reach the API to check the key; saving it anyway." ;;
  esac
  (umask 077 && printf '%s\n' "$key" >"$DIR/farsirouter-key")
  say "Key saved. OpenCode stores it the next time it starts."
else
  say "No key yet. In OpenCode run /connect, choose FarsiRouter and paste your key."
  say "Create a key at $SITE/keys"
fi

say ""
say "Done. Open OpenCode (restart it if it is running), run /models and pick a FarsiRouter model."
