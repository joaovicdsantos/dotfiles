# Dotfiles (`minimal`)

Minimal terminal dotfiles for **Debian** (and derivatives like Armbian/Ubuntu) homelabs and servers on **`arm64`** (e.g., Orange Pi) and **`x86_64`** (e.g., Beelink).

## Stack

- **Shell:** `zsh` + [Oh My Zsh](https://ohmyz.sh) (`zsh-syntax-highlighting`, `zsh-autosuggestions`)
- **Prompt:** [Starship](https://starship.rs)
- **Multiplexer:** `tmux`
- **Editor:** [Neovim](https://neovim.io) (official GitHub Releases tarball) + `ripgrep` + `fd-find`
- **Symlink management:** [GNU Stow](https://www.gnu.org/software/stow/) (`>= 2.4`, `--dotfiles --no-folding`)

## Layout

Files prefixed with `dot-` are linked into `$HOME` with `dot-` translated to `.` via GNU Stow's `--dotfiles` option:

```text
dot-zshrc           -> ~/.zshrc
dot-tmux.conf       -> ~/.tmux.conf
dot-config/
├── starship.toml   -> ~/.config/starship.toml
└── nvim/           -> ~/.config/nvim/
```

Non-dotfile files (`README.md`, `install.sh`, `.git*`) are excluded via [`.stow-local-ignore`](.stow-local-ignore).

## Quick Install

```bash
git clone -b minimal https://github.com/joaovicdsantos/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` is idempotent and handles:
1. Architecture detection (`x86_64` and `aarch64`/`arm64`).
2. Base Debian packages via `apt` (`git`, `curl`, `unzip`, `build-essential`, `stow`, `zsh`, `tmux`, `ripgrep`, `fd-find`).
3. Symlink `~/.local/bin/fd -> $(which fdfind)`.
4. Unattended Oh My Zsh install (preserving `.zshrc`) + `zsh-syntax-highlighting` and `zsh-autosuggestions`.
5. Starship install (`/usr/local/bin/starship`).
6. Official Neovim tarball install in `/opt/nvim-linux-<arch>` symlinked to `/usr/local/bin/nvim`.
7. Automatic backup of conflicting dotfiles (`~/.dotfiles-backup-<timestamp>/`) followed by `stow --dotfiles --no-folding --restow`.
8. Setting `zsh` as the default login shell.

### Installer Options

- `./install.sh --nightly` — install Neovim nightly instead of `latest` stable.
- `./install.sh --force-nvim` — re-download and reinstall Neovim even if already present.
- `./install.sh --no-chsh` — skip changing the default login shell.

## Manual Stow Usage

If dependencies are already installed, apply or manage symlinks manually from the repository root:

```bash
# Apply dotfiles (individual file symlinks; avoids directory folding)
stow --dotfiles --no-folding .

# Re-apply and prune stale symlinks after pulling updates
stow --dotfiles --no-folding -R .

# Remove all symlinks managed by this repo
stow --dotfiles -D .
```

## Notes

- **GNU Stow `--no-folding` and `snacks.nvim`:** `--no-folding` creates real directories under `~/.config/nvim` with individual file symlinks so generated files never dirty the git repo. Because `ripgrep` skips symlinks by default, `follow = true` is explicitly enabled on `picker.sources.files` and `picker.sources.grep` in `dot-config/nvim/lua/plugins/navigation.lua`.
- **GNU Stow `>= 2.4`:** Required for `--dotfiles` to properly rename directories such as `dot-config` to `.config`.
- **Debian `fd-find`:** Debian ships `fd` as `fdfind`. The installer links `~/.local/bin/fd -> $(which fdfind)`, and `dot-zshrc` ensures both `~/.local/bin` and `/usr/local/bin` are in `PATH`.
- **Neovim installation:** Debian stable's `apt` package is too old for this config, and `.deb` packages from `sid` can break on dependencies. Installing the official GitHub Releases tarball under `/opt/nvim-linux-<arch>` with a `/usr/local/bin/nvim` symlink works cleanly on both `arm64` and `x86_64`.
