#!/bin/sh
# OS packages every agent session expects: git, build tools, Node, gh, tmux.
set -eu
. /tmp/agents.env

apt-get update
apt-get -y upgrade
apt-get install -y --no-install-recommends \
  build-essential ca-certificates curl git git-lfs gnupg jq less \
  openssh-client python3 python3-pip python3-venv ripgrep tmux unzip zip

curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash -
apt-get install -y --no-install-recommends nodejs

install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
  -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
  > /etc/apt/sources.list.d/github-cli.list
apt-get update
apt-get install -y gh

apt-get clean
rm -rf /var/lib/apt/lists/*
