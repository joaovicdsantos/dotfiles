#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

NVIM_NIGHTLY=false
FORCE_NVIM=false
NO_CHSH=false
ARCH=""
TMP_DIR=""

log() {
  printf '[INFO] %s\n' "$*"
}

warn() {
  printf '[WARN] %s\n' "$*" >&2
}

die() {
  printf '[ERROR] %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Idempotent installer for the minimal dotfiles branch on Debian-based
systems (arm64 / x86_64).

Options:
  --nightly      Install Neovim nightly instead of the latest stable release
  --force-nvim   Re-download and reinstall Neovim even if already installed
  --no-chsh      Skip changing the default login shell to zsh
  -h, --help     Show this help message
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --nightly)
        NVIM_NIGHTLY=true
        ;;
      --force-nvim)
        FORCE_NVIM=true
        ;;
      --no-chsh)
        NO_CHSH=true
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "Unknown option: $1 (use --help for usage)"
        ;;
    esac
    shift
  done
}

run_root() {
  if [[ "${EUID}" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

check_environment() {
  if ! command -v apt-get >/dev/null 2>&1; then
    die "apt-get not found. This installer targets Debian and Debian derivatives (Armbian/Ubuntu)."
  fi

  if [[ "${EUID}" -ne 0 ]] && ! command -v sudo >/dev/null 2>&1; then
    die "This script requires root privileges or sudo."
  fi
}

detect_arch() {
  local machine
  machine="$(uname -m)"
  case "${machine}" in
    x86_64|amd64)
      ARCH="x86_64"
      ;;
    aarch64|arm64)
      ARCH="arm64"
      ;;
    *)
      die "Unsupported architecture: ${machine}. Supported architectures: x86_64, aarch64/arm64."
      ;;
  esac
  log "Detected architecture: ${ARCH} (uname -m: ${machine})"
}

install_apt_packages() {
  local packages=(
    ca-certificates
    git
    curl
    unzip
    build-essential
    stow
    zsh
    tmux
    ripgrep
    fd-find
  )

  log "Installing base packages via apt: ${packages[*]}"
  run_root env DEBIAN_FRONTEND=noninteractive apt-get update
  run_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${packages[@]}"
}

check_stow_version() {
  local stow_ver
  stow_ver="$(stow --version | awk '{print $NF}')"
  if dpkg --compare-versions "${stow_ver}" lt "2.4"; then
    die "GNU Stow ${stow_ver} detected, but >= 2.4 is required for '--dotfiles' directory renaming (dot-config -> .config). Please upgrade stow (e.g. via backports) and re-run."
  fi
  log "GNU Stow version: ${stow_ver}"
}

setup_fd_symlink() {
  local fdfind_bin
  fdfind_bin="$(command -v fdfind || true)"
  [[ -n "${fdfind_bin}" ]] || die "fdfind binary not found after installing fd-find."

  mkdir -p "${HOME}/.local/bin"
  ln -sfn "${fdfind_bin}" "${HOME}/.local/bin/fd"
  log "Linked ${HOME}/.local/bin/fd -> ${fdfind_bin}"
}

install_oh_my_zsh() {
  if [[ -d "${HOME}/.oh-my-zsh" ]]; then
    log "Oh My Zsh already installed at ${HOME}/.oh-my-zsh"
    return
  fi

  log "Installing Oh My Zsh (unattended)..."
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
    "" --unattended --keep-zshrc
}

install_omz_plugins() {
  local zsh_custom="${ZSH_CUSTOM:-${HOME}/.oh-my-zsh/custom}"
  local plugins_dir="${zsh_custom}/plugins"
  mkdir -p "${plugins_dir}"

  local plugins=(
    "zsh-syntax-highlighting|https://github.com/zsh-users/zsh-syntax-highlighting.git"
    "zsh-autosuggestions|https://github.com/zsh-users/zsh-autosuggestions.git"
  )

  local entry name url dest
  for entry in "${plugins[@]}"; do
    name="${entry%%|*}"
    url="${entry#*|}"
    dest="${plugins_dir}/${name}"

    if [[ -d "${dest}" ]]; then
      log "Oh My Zsh plugin already installed: ${name}"
    else
      log "Cloning Oh My Zsh plugin: ${name}..."
      git clone --depth 1 "${url}" "${dest}"
    fi
  done
}

install_starship() {
  if command -v starship >/dev/null 2>&1; then
    log "Starship already installed: $(starship --version)"
    return
  fi

  log "Installing Starship into /usr/local/bin..."
  curl -fsSL https://starship.rs/install.sh | run_root sh -s -- -y -b /usr/local/bin
}

install_neovim() {
  local install_dir="/opt/nvim-linux-${ARCH}"
  local nvim_bin="${install_dir}/bin/nvim"
  local symlink_path="/usr/local/bin/nvim"
  local tarball_name="nvim-linux-${ARCH}.tar.gz"
  local release_url

  if [[ "${NVIM_NIGHTLY}" == "true" ]]; then
    release_url="https://github.com/neovim/neovim/releases/download/nightly/${tarball_name}"
  else
    release_url="https://github.com/neovim/neovim/releases/latest/download/${tarball_name}"
  fi

  if [[ -x "${nvim_bin}" && "${NVIM_NIGHTLY}" == "false" && "${FORCE_NVIM}" == "false" ]]; then
    run_root ln -sfn "${nvim_bin}" "${symlink_path}"
    log "Neovim already installed: $("${nvim_bin}" --version | head -n 1) (use --force-nvim or --nightly to replace)"
    return
  fi

  TMP_DIR="$(mktemp -d)"
  local archive="${TMP_DIR}/${tarball_name}"

  log "Downloading Neovim from ${release_url}..."
  curl -fL --retry 3 --output "${archive}" "${release_url}"

  log "Extracting Neovim into ${install_dir}..."
  tar -xzf "${archive}" -C "${TMP_DIR}"

  local extracted_dir="${TMP_DIR}/nvim-linux-${ARCH}"
  [[ -x "${extracted_dir}/bin/nvim" ]] || die "Unexpected tarball layout: ${extracted_dir}/bin/nvim not found."

  run_root rm -rf "${install_dir}"
  run_root mv "${extracted_dir}" "${install_dir}"
  run_root ln -sfn "${nvim_bin}" "${symlink_path}"

  rm -rf "${TMP_DIR}"
  TMP_DIR=""

  log "Installed Neovim: $("${symlink_path}" --version | head -n 1)"
}

# Translate a relative repo path according to GNU Stow's --dotfiles rules
# (every path component beginning with "dot-" becomes ".").
translate_dot_path() {
  local rel="$1"
  local out=""
  local part
  local IFS='/'

  read -r -a parts <<< "${rel}"
  for part in "${parts[@]}"; do
    if [[ "${part}" == dot-* ]]; then
      part=".${part#dot-}"
    fi
    if [[ -z "${out}" ]]; then
      out="${part}"
    else
      out="${out}/${part}"
    fi
  done

  printf '%s' "${out}"
}

backup_conflicts_and_stow() {
  local backup_dir="${HOME}/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
  local backed_up=false

  backup_item() {
    local target="$1"
    local rel_dst="$2"
    local dest="${backup_dir}/${rel_dst}"
    mkdir -p "$(dirname "${dest}")"
    mv "${target}" "${dest}"
    backed_up=true
    warn "Backed up conflicting path: ${target} -> ${dest}"
  }

  local top_entry src rel_src rel_dst target
  for top_entry in "${REPO_DIR}"/dot-*; do
    [[ -e "${top_entry}" || -L "${top_entry}" ]] || continue

    while IFS= read -r -d '' src; do
      rel_src="${src#"${REPO_DIR}/"}"
      rel_dst="$(translate_dot_path "${rel_src}")"
      target="${HOME}/${rel_dst}"

      # Check intermediate directories for folded or conflicting symlinks
      local dir_rel cur_dir resolved_dir
      dir_rel="$(dirname "${rel_dst}")"
      if [[ "${dir_rel}" != "." ]]; then
        cur_dir="${HOME}"
        local IFS='/'
        read -r -a dir_parts <<< "${dir_rel}"
        unset IFS
        local seg
        for seg in "${dir_parts[@]}"; do
          cur_dir="${cur_dir}/${seg}"
          if [[ -L "${cur_dir}" ]]; then
            resolved_dir="$(readlink -f "${cur_dir}" || true)"
            if [[ "${resolved_dir}" == "${REPO_DIR}"* ]]; then
              log "Unfolding previously folded symlink directory: ${cur_dir}"
              rm "${cur_dir}"
            else
              backup_item "${cur_dir}" "${cur_dir#"${HOME}/"}"
            fi
          fi
        done
      fi

      # Check target file itself
      if [[ -e "${target}" || -L "${target}" ]]; then
        if [[ -L "${target}" && "$(readlink -f "${target}" || true)" == "$(readlink -f "${src}")" ]]; then
          continue
        fi
        backup_item "${target}" "${rel_dst}"
      fi
    done < <(find "${top_entry}" \( -type f -o -type l \) -print0)
  done

  if [[ "${backed_up}" == "true" ]]; then
    log "Conflicting files saved to: ${backup_dir}"
  fi

  log "Applying dotfiles with GNU Stow (--dotfiles --no-folding)..."
  (
    cd "${REPO_DIR}"
    stow --dotfiles --no-folding --restow -t "${HOME}" .
  )
}

set_default_shell() {
  if [[ "${NO_CHSH}" == "true" ]]; then
    log "Skipping default shell change (--no-chsh)."
    return
  fi

  local zsh_bin current_shell target_user
  zsh_bin="$(command -v zsh || true)"
  [[ -n "${zsh_bin}" ]] || { warn "zsh not found; skipping chsh."; return; }

  # Prefer an exact entry listed in /etc/shells when available
  if [[ -r /etc/shells ]] && ! grep -qxF "${zsh_bin}" /etc/shells; then
    local alt_zsh
    alt_zsh="$(grep -E '(^|/)zsh$' /etc/shells | head -n 1 || true)"
    if [[ -n "${alt_zsh}" && -x "${alt_zsh}" ]]; then
      zsh_bin="${alt_zsh}"
    fi
  fi

  target_user="${USER:-$(id -un)}"
  current_shell="$(getent passwd "${target_user}" | cut -d: -f7 || true)"

  if [[ -n "${current_shell}" && "$(readlink -f "${current_shell}" || true)" == "$(readlink -f "${zsh_bin}")" ]]; then
    log "Default shell is already zsh (${current_shell})."
    return
  fi

  log "Setting default shell for ${target_user} to ${zsh_bin}..."
  if ! run_root chsh -s "${zsh_bin}" "${target_user}"; then
    warn "Could not change default shell automatically. Run manually: chsh -s ${zsh_bin}"
  fi
}

main() {
  parse_args "$@"
  check_environment
  detect_arch
  install_apt_packages
  check_stow_version
  setup_fd_symlink
  install_oh_my_zsh
  install_omz_plugins
  install_starship
  install_neovim
  backup_conflicts_and_stow
  set_default_shell

  log "Done! Start a new zsh session (or run 'exec zsh') to apply the new environment."
}

main "$@"
