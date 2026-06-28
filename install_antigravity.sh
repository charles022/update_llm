#!/usr/bin/env bash
set -euo pipefail

# ./install_antigravity.sh install
# ./install_antigravity.sh update
# ./install_antigravity.sh status
# ./install_antigravity.sh remove

# call with...
# agy # cli
# antigravity-cli # cli
# antigravity # gui
# antigravity-ide # ide

usage() {
  cat <<'EOF'
Usage: ./install_antigravity.sh [install|update|remove|status]

Installs Antigravity user-locally:
  CLI:         ~/.local/bin/agy
  Desktop app: ~/.local/opt/antigravity + ~/.local/bin/antigravity
  IDE:         ~/.local/opt/antigravity-ide + ~/.local/bin/antigravity-ide

No sudo is used. Re-run install/update to refresh desktop app and IDE from
Google's current release feeds. The CLI self-updates during regular runs.
EOF
}

require_cmds() {
  for cmd in curl find mkdir mktemp rm sed tar tr; do
    command -v "$cmd" >/dev/null 2>&1 || {
      echo "Missing required command: $cmd" >&2
      exit 1
    }
  done
}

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

install_cli() {
  if command -v agy >/dev/null 2>&1 || [ -x "$HOME/.local/bin/agy" ]; then
    echo "Antigravity CLI already exists. It self-updates during regular runs."
    return
  fi

  echo "Installing Antigravity CLI..."
  curl -4 -fsSL https://antigravity.google/cli/install.sh | bash
}

update_cli() {
  if command -v agy >/dev/null 2>&1; then
    echo "Updating Antigravity CLI..."
    agy update
    return
  fi

  install_cli
}

install_desktop() {
  local release version execution_id
  release="$(latest_release "https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/releases")"
  version="${release%% *}"
  execution_id="${release#* }"
  if [ -z "$version" ] || [ -z "$execution_id" ] || [ "$version" = "$execution_id" ]; then
    echo "Could not parse latest Antigravity desktop release." >&2
    exit 1
  fi

  install_archive \
    "Antigravity desktop app $version" \
    "$HOME/.local/opt/antigravity" \
    "antigravity" \
    "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${execution_id}/$(linux_artifact_arch)/Antigravity.tar.gz" \
    "Antigravity" \
    "antigravity"
}

install_ide() {
  local release version execution_id
  release="$(latest_release "https://antigravity-ide-auto-updater-974169037036.us-central1.run.app/releases")"
  version="${release%% *}"
  execution_id="${release#* }"
  if [ -z "$version" ] || [ -z "$execution_id" ] || [ "$version" = "$execution_id" ]; then
    echo "Could not parse latest Antigravity IDE release." >&2
    exit 1
  fi

  install_archive \
    "Antigravity IDE $version" \
    "$HOME/.local/opt/antigravity-ide" \
    "antigravity-ide" \
    "https://edgedl.me.gvt1.com/edgedl/release2/j0qc3/antigravity/stable/${version}-${execution_id}/$(linux_artifact_arch)/Antigravity%20IDE.tar.gz" \
    "antigravity-ide" \
    "antigravity"
}

install_all() {
  require_cmds
  install_cli
  install_desktop
  install_ide
}

update_all() {
  require_cmds
  update_cli
  install_desktop
  install_ide
}

remove_all() {
  rm -f "$HOME/.local/bin/agy"
  rm -f "$HOME/.local/bin/antigravity"
  rm -f "$HOME/.local/bin/antigravity-ide"
  rm -rf "$HOME/.local/opt/antigravity"
  rm -rf "$HOME/.local/opt/antigravity-ide"
  rm -rf "$HOME/.cache/antigravity/staging"
  echo "Removed Antigravity CLI, desktop app, and IDE user-local files."
}

status_one() {
  if [ -e "$2" ]; then
    printf '%-18s %s\n' "$1:" "$2"
  else
    printf '%-18s %s\n' "$1:" "not installed"
  fi
}

status_all() {
  status_one "CLI" "$HOME/.local/bin/agy"
  status_one "Desktop app" "$HOME/.local/bin/antigravity"
  status_one "IDE" "$HOME/.local/bin/antigravity-ide"
}

case "${1:-install}" in
  install) install_all ;;
  update) update_all ;;
  remove|uninstall) remove_all ;;
  status) status_all ;;
  -h|--help|help) usage ;;
  *)
    usage >&2
    exit 1
    ;;
esac
