# Dotfiles
<img width="2560" height="1080" alt="image" src="https://github.com/user-attachments/assets/ef810729-4a13-4c03-ad9c-93b9d34f1236" />

Branch `niri`: user config for the [nula-linux](https://github.com/joaovicdsantos/nula-linux) image
(niri + waybar). The image's `nula-bootstrap` clones this branch and applies it.

## Requirements
- Tmux, Neovim, kitty, zsh
- Font: JetBrainsMono Nerd Font (`cask "font-jetbrains-mono-nerd-font"` in the Brewfile)
- Optional (the zsh config opens without them):
  - [oh-my-zsh](https://ohmyz.sh) in `~/.oh-my-zsh`, with the custom plugins
    `zsh-syntax-highlighting` and `zsh-autosuggestions`
  - [SDKMAN](https://sdkman.io), `starship`, `eza`, `cargo`

## Layout
- `dot-*` — linked into `$HOME` by GNU Stow (`dot-` becomes `.`).
- `packages/Brewfile` — restored with `brew bundle install --no-upgrade`.
- `packages/flatpaks.system.txt`, `packages/flatpaks.user.txt` — one Flatpak app ID per line
  (`#` comments allowed). Restoring only adds, never removes.
- `packages/` is ignored by Stow (`.stow-local-ignore`).

## Usage
On nula-linux: `nula-bootstrap`. By hand:
1. Clone the repository: `git clone -b niri https://github.com/joaovicdsantos/dotfiles.git ~/Workspace/dotfiles`
2. Run `stow --dotfiles --no-folding .` (needs GNU Stow >= 2.4)
3. Make your own changes.

To refresh the package lists:
```bash
brew bundle dump --file=packages/Brewfile --force
flatpak list --system --app --columns=application > packages/flatpaks.system.txt
flatpak list --user --app --columns=application > packages/flatpaks.user.txt
```
