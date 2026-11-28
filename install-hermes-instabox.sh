#!/usr/bin/env bash
# Hermes Agent — InstaBox (vps1) persistent install
#
# Installs Nous Research Hermes Agent to /data/home/hermes, the only path
# that survives InstaBox power-off / suspend. Everything else on the box
# (/root, /usr, /opt, /tmp) is wiped when the machine suspends.
#
# Usage — on the InstaBox dev machine, as root:
#   curl -fsSL <this script's URL> | bash
#
# After install:
#   export PATH="/data/home/bin:$PATH"      # or: bash /data/home/hermes/restore.sh
#   hermes setup                             # choose model provider
#   hermes --version && hermes doctor
#
# Notes:
# - Runs non-interactive (required for curl|bash); the model-provider wizard
#   is skipped and done afterwards with `hermes setup`.
# - Browser + computer-use driver are skipped to keep the install light;
#   add them later with `hermes pm install chromium` / `hermes pm install cua-driver`.
set -euo pipefail

HERMES_HOME="/data/home/hermes"
BIN_DIR="/data/home/bin"
INSTALLER_URL="https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh"

# --- sanity checks ---
if [ ! -d /data/home ]; then
  echo "error: /data/home not found. This installer is for InstaBox (vps1)." >&2
  exit 1
fi
command -v curl >/dev/null 2>&1 || { echo "error: curl not found." >&2; exit 1; }
command -v git >/dev/null 2>&1 || { echo "error: git not found (Hermes installer prerequisite)." >&2; exit 1; }

# disk space: uv + Python 3.11 + Node + checkout need room
avail_kb="$(df -k --output=avail /data/home 2>/dev/null | tail -n 1 | tr -d ' ')"
if [ "${avail_kb:-0}" -lt 2097152 ]; then
  echo "warn: less than 2 GB free in /data/home (${avail_kb} KB). Install may fail." >&2
fi

mkdir -p "$HERMES_HOME" "$BIN_DIR"
export HERMES_HOME

echo "==> Installing Hermes Agent to $HERMES_HOME ..."
curl -fsSL "$INSTALLER_URL" | bash -s -- \
  --hermes-home "$HERMES_HOME" \
  --non-interactive \
  --skip-browser \
  --skip-computer-use

# --- persistent launcher ---
# The installer publishes the `hermes` command to ~/.local/bin/hermes, which
# lives under /root and is wiped on suspend. Point a copy at /data/home/bin.
if [ -e "$HOME/.local/bin/hermes" ]; then
  real_target="$(readlink -f "$HOME/.local/bin/hermes")"
  ln -sf "$real_target" "$BIN_DIR/hermes"
  echo "==> launcher: $BIN_DIR/hermes -> $real_target"
else
  echo "warn: ~/.local/bin/hermes not found after install; see $HERMES_HOME/logs/install.log" >&2
fi

# --- restore helper (run after each resume) ---
cat > "$HERMES_HOME/restore.sh" <<'RESTORE_EOF'
#!/usr/bin/env bash
# After an InstaBox resume, ~/.local/bin is gone. Re-link hermes and fix PATH.
set -euo pipefail
mkdir -p "$HOME/.local/bin"
[ -e /data/home/bin/hermes ] && ln -sf /data/home/bin/hermes "$HOME/.local/bin/hermes"
export PATH="/data/home/bin:$PATH"
echo "hermes: $(command -v hermes || echo /data/home/bin/hermes)"
RESTORE_EOF
chmod +x "$HERMES_HOME/restore.sh"

echo "==> Done."
echo "    PATH:  export PATH=\"/data/home/bin:\$PATH\"   (or run: bash $HERMES_HOME/restore.sh)"
echo "    Setup: hermes setup        # choose model provider"
echo "    Check: hermes --version && hermes doctor"
