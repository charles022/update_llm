#!/usr/bin/env bash
set -euo pipefail

# update_llm.sh — install AND update LLM interfaces with non-npm "recommended" methods.
#
# Idempotent and flag-free: the SAME command installs whatever is missing and
# updates whatever is already present. Just run ./update_llm.sh.
#
#   Claude Code CLI   -> official Anthropic dnf RPM repo (stable)    -> claude
#   Codex CLI         -> official OpenAI standalone installer        -> codex
#   Antigravity CLI   -> official Google install script              -> agy
#   Antigravity GUI   -> user-local tarball from Google release feed -> antigravity
#   Antigravity IDE   -> user-local tarball from Google release feed -> antigravity-ide
#
# Deliberately NOT managed here:
#   - Gemini CLI: no clean non-npm path; existing npm copy is left untouched.
#   - Claude desktop GUI: no official Linux app yet.
#   - Old npm copies of claude/codex/gemini: a separate cleanup/migration script
#     will remove those. This script only WARNS when an old npm copy shadows a
#     freshly installed binary on PATH.

require_cmds() {
  for cmd in curl find mkdir mktemp rm sed tar tr; do
    command -v "$cmd" >/dev/null 2>&1 || {
      echo "Missing required command: $cmd" >&2
      exit 1
    }
  done
}

# ---------------------------------------------------------------------------
# Claude Code CLI — official Anthropic dnf RPM repo (stable channel)
# ---------------------------------------------------------------------------
install_claude_code() {
  command -v dnf >/dev/null 2>&1 || {
    echo "dnf not found; skipping Claude Code CLI." >&2
    return 1
  }
  echo "==> Claude Code CLI (dnf RPM repo, stable channel)"
  echo "    Verify the repo GPG key fingerprint on first import:"
  echo "    31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE"

  sudo tee /etc/yum.repos.d/claude-code.repo >/dev/null <<'EOF'
[claude-code]
name=Claude Code
baseurl=https://downloads.claude.ai/claude-code/rpm/stable
enabled=1
gpgcheck=1
gpgkey=https://downloads.claude.ai/keys/claude-code.asc
EOF

  # `dnf install` both installs and upgrades to the newest available version.
  sudo dnf install --refresh -y claude-code
}

# ---------------------------------------------------------------------------
# Codex CLI — official OpenAI standalone installer (rerun = upgrade)
# ---------------------------------------------------------------------------
install_codex() {
  echo "==> Codex CLI (official standalone installer)"
  curl -fsSL https://chatgpt.com/codex/install.sh | sh
}

# ---------------------------------------------------------------------------
# Antigravity CLI — official Google install script (self-updates via `agy update`)
# ---------------------------------------------------------------------------
install_antigravity_cli() {
  echo "==> Antigravity CLI (official install script)"
  if command -v agy >/dev/null 2>&1; then
    agy update
  else
    curl -4 -fsSL https://antigravity.google/cli/install.sh | bash
  fi
}

# ---------------------------------------------------------------------------
# Antigravity desktop GUI + IDE — user-local tarballs from Google's release feeds
# (lifted from install_antigravity.sh; re-running refreshes to the latest build)
# ---------------------------------------------------------------------------
linux_artifact_arch() {
  case "$(uname -m)" in
    x86_64|amd64) printf '%s\n' "linux-x64" ;;
    arm64|aarch64) printf '%s\n' "linux-arm" ;;
    *)
      echo "Unsupported architecture: $(uname -m)" >&2
      exit 1
      ;;
  esac
}

latest_release() {
  curl -4 -fsSL "$1" |
    tr '{' '\n' |
    sed -n 's/.*"version":"\([^"]*\)","execution_id":"\([^"]*\)".*/\1 \2/p; t done; b; :done q' |
    tr -d '/'
}

find_launcher() {
  find "$1" -type f -perm -111 \
    \( -name "$2" -o -name "$3" -o -name "antigravity" \) |
    head -n 1
}

install_archive() {
  local app_name="$1"
  local install_root="$2"
  local launcher_name="$3"
  local url="$4"
  local executable_name="$5"
  local fallback_name="$6"
  local tmp_dir
  local launcher

  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "${tmp_dir:-}"' RETURN

  echo "Downloading $app_name..."
  curl -4 -fL "$url" -o "$tmp_dir/archive.tar.gz"

  rm -rf "$install_root/current"
  mkdir -p "$install_root/current"
  tar -xzf "$tmp_dir/archive.tar.gz" -C "$install_root/current"

  launcher="$(find_launcher "$install_root/current" "$executable_name" "$fallback_name")"
  if [ -z "$launcher" ]; then
    echo "Could not find a launcher binary for $app_name under $install_root/current" >&2
    exit 1
  fi

  mkdir -p "$HOME/.local/bin"
  ln -sfn "$launcher" "$HOME/.local/bin/$launcher_name"
  echo "Installed $app_name: $HOME/.local/bin/$launcher_name -> $launcher"
}

install_antigravity_desktop() {
  echo "==> Antigravity desktop GUI (user-local tarball)"
  local release version execution_id
  release="$(latest_release "https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/releases")"
  version="${release%% *}"
  execution_id="${release#* }"
  if [ -z "$version" ] || [ -z "$execution_id" ] || [ "$version" = "$execution_id" ]; then
    echo "Could not parse latest Antigravity desktop release." >&2
    return 1
  fi

  install_archive \
    "Antigravity desktop app $version" \
    "$HOME/.local/opt/antigravity" \
    "antigravity" \
    "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${execution_id}/$(linux_artifact_arch)/Antigravity.tar.gz" \
    "Antigravity" \
    "antigravity"
}

install_antigravity_ide() {
  echo "==> Antigravity IDE (user-local tarball)"
  local release version execution_id
  release="$(latest_release "https://antigravity-ide-auto-updater-974169037036.us-central1.run.app/releases")"
  version="${release%% *}"
  execution_id="${release#* }"
  if [ -z "$version" ] || [ -z "$execution_id" ] || [ "$version" = "$execution_id" ]; then
    echo "Could not parse latest Antigravity IDE release." >&2
    return 1
  fi

  install_archive \
    "Antigravity IDE $version" \
    "$HOME/.local/opt/antigravity-ide" \
    "antigravity-ide" \
    "https://edgedl.me.gvt1.com/edgedl/release2/j0qc3/antigravity/stable/${version}-${execution_id}/$(linux_artifact_arch)/Antigravity%20IDE.tar.gz" \
    "antigravity-ide" \
    "antigravity"
}

# ---------------------------------------------------------------------------
# Post-run checks: warn (do not remove) when an old npm copy shadows a new install
# ---------------------------------------------------------------------------
warn_npm_conflicts() {
  echo
  echo "==> Post-install checks"
  local p

  p="$(command -v claude || true)"
  if [ -n "$p" ] && [ "$p" != "/usr/bin/claude" ]; then
    echo "WARNING: 'claude' resolves to $p, shadowing the dnf install at /usr/bin/claude."
    echo "         The new version is not active until that copy is removed (cleanup script)."
  fi

  p="$(command -v codex || true)"
  if [ -n "$p" ] && [[ "$p" == /usr/local/* ]]; then
    echo "WARNING: 'codex' resolves to $p (an npm global), which may shadow the standalone install."
    echo "         It will not be active until that copy is removed (cleanup script)."
  fi

  if command -v npm >/dev/null 2>&1 &&
     npm ls -g --depth=0 2>/dev/null | grep -q '@google/gemini-cli'; then
    echo "NOTE: Gemini CLI npm install left untouched by design (not managed here)."
  fi
}

main() {
  require_cmds
  for step in \
    install_claude_code \
    install_codex \
    install_antigravity_cli \
    install_antigravity_desktop \
    install_antigravity_ide; do
    "$step" || echo "WARNING: $step failed; continuing." >&2
  done
  warn_npm_conflicts
  echo
  echo "Done."
}

main "$@"
