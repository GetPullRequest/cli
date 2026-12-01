#!/bin/sh
# gpr daemon plus its ACP adapters (claude-agent-acp, codex-acp). The release
# installer drops the adapters next to gpr, which is where the daemon looks.
set -eu

curl -fsSL https://getpullrequest.com/install -o /tmp/gpr-install.sh
GPR_VERSION="${GPR_VERSION:-latest}" GPR_INSTALL_DIR=/usr/local/bin \
  bash /tmp/gpr-install.sh
rm -f /tmp/gpr-install.sh
chmod 0755 /usr/local/bin/gpr /usr/local/bin/claude-agent-acp /usr/local/bin/codex-acp

# cloud-init writes the unit and env per VM; only the directories are baked.
install -d -m 0755 /etc/gpr
