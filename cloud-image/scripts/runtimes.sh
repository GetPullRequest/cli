#!/bin/sh
# Language runtimes and package managers agents reach for: Go, Rust, Java,
# Bun, pnpm, yarn, uv and Docker. Node and Python come from base.sh. Everything
# is system-wide so the gpr user (created per VM) finds it on PATH.
# The backend's no-image fallback (cloud_init.py) runs a copy of this file;
# tests/test_cloud_machines.py fails if the two differ.
set -eu
export DEBIAN_FRONTEND=noninteractive
arch="$(dpkg --print-architecture)"

apt-get update
apt-get install -y --no-install-recommends \
  openjdk-21-jdk-headless maven docker.io docker-buildx docker-compose-v2
systemctl enable docker || true

# Go: the current stable release from go.dev.
go_version="$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n1)"
curl -fsSL "https://go.dev/dl/${go_version}.linux-${arch}.tar.gz" -o /tmp/go.tgz
rm -rf /usr/local/go
tar -C /usr/local -xzf /tmp/go.tgz
rm -f /tmp/go.tgz
ln -sf /usr/local/go/bin/go /usr/local/bin/go
ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt

# Rust: one shared toolchain under /opt/rust. Each user keeps their own
# CARGO_HOME (~/.cargo) for the registry cache and cargo install.
export RUSTUP_HOME=/opt/rust/rustup CARGO_HOME=/opt/rust/cargo
curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal
/opt/rust/cargo/bin/rustup component add rustfmt clippy
chmod -R a+rX /opt/rust
for tool in /opt/rust/cargo/bin/*; do
  name="$(basename "$tool")"
  printf '#!/bin/sh\nexport RUSTUP_HOME="${RUSTUP_HOME:-/opt/rust/rustup}"\nexec %s "$@"\n' \
    "$tool" > "/usr/local/bin/$name"
  chmod 0755 "/usr/local/bin/$name"
done

# Bun.
curl -fsSL https://bun.sh/install | BUN_INSTALL=/opt/bun bash
chmod -R a+rX /opt/bun
ln -sf /opt/bun/bin/bun /usr/local/bin/bun
ln -sf /opt/bun/bin/bun /usr/local/bin/bunx

# uv (Python projects and tools).
curl -LsSf https://astral.sh/uv/install.sh \
  | env UV_INSTALL_DIR=/usr/local/bin UV_NO_MODIFY_PATH=1 sh

# pnpm and yarn.
npm install -g --no-fund --no-audit pnpm yarn

apt-get clean
