#!/bin/sh
# Fail the build if anything the daemon needs is missing, so a broken image is
# never published to the gallery.
set -u
missing=0

check() {
  if command -v "$1" >/dev/null 2>&1; then
    printf '%-18s %s\n' "$1" "$(timeout 30 "$1" --version </dev/null 2>/dev/null | head -n1)"
  else
    printf '%-18s MISSING\n' "$1"
    missing=1
  fi
}

optional() {
  if command -v "$1" >/dev/null 2>&1; then
    printf '%-18s %s\n' "$1" "$(timeout 30 "$1" --version </dev/null 2>/dev/null | head -n1)"
  else
    printf '%-18s not installed (optional)\n' "$1"
  fi
}

# Adapters speak ACP on stdin, so only check that they are present.
for adapter in claude-agent-acp codex-acp; do
  if [ -x "/usr/local/bin/${adapter}" ]; then
    printf '%-18s present\n' "$adapter"
  else
    printf '%-18s MISSING\n' "$adapter"
    missing=1
  fi
done

for bin in gpr agy claude codex cursor-agent gemini qwen opencode copilot git node \
  gh tmux python3 go cargo rustc java mvn bun uv pnpm yarn docker; do
  check "$bin"
done
optional cline
optional kiro-cli

exit "$missing"
