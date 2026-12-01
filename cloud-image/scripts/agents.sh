#!/bin/sh
# Agent CLIs, installed system-wide so the gpr user (created when each VM is
# provisioned) finds them on PATH without a per-user install.
set -eu
. /tmp/agents.env

npm install -g --no-fund --no-audit \
  "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
  "@openai/codex@${CODEX_VERSION}" \
  "@google/gemini-cli@${GEMINI_CLI_VERSION}" \
  "@qwen-code/qwen-code@${QWEN_CODE_VERSION}" \
  "opencode-ai@${OPENCODE_VERSION}" \
  "@github/copilot@${COPILOT_VERSION}"

# Cline's CLI is newer; do not fail the image if its package moves.
npm install -g --no-fund --no-audit "cline@${CLINE_VERSION}" \
  || echo "warning: cline was not installed" >&2

# Vendor installers write under $HOME. Give each its own root under /opt and
# link the binary into /usr/local/bin so every user can run it.
vendor_install() {
  name="$1"; url="$2"; bin="$3"
  root="/opt/agents/${name}"
  mkdir -p "$root"
  HOME="$root" sh -c "curl -fsSL '$url' | bash"
  target="$(find "$root" -type f -name "$bin" -perm -u+x | head -n1)"
  link="$(find "$root" -name "$bin" \( -type l -o -type f \) -path '*/bin/*' | head -n1)"
  [ -n "$link" ] || link="$target"
  [ -n "$link" ] || return 1
  ln -sf "$link" "/usr/local/bin/${bin}"
  chmod -R a+rX "$root"
}

if [ "${INSTALL_CURSOR}" = "1" ]; then
  vendor_install cursor https://cursor.com/install cursor-agent
fi
if [ "${INSTALL_AGY}" = "1" ]; then
  vendor_install agy https://antigravity.google/cli/install.sh agy
fi
if [ "${INSTALL_KIRO}" = "1" ]; then
  vendor_install kiro https://cli.kiro.dev/install kiro-cli \
    || echo "warning: kiro-cli was not installed" >&2
fi

npm cache clean --force
