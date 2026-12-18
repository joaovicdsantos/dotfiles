# Dotfiles
![niri desktop with the Noctalia bar and Alacritty](assets/niri.png)

Branch `niri`: my user config for [niri](https://github.com/niri-wm/niri) with the Noctalia shell.

## Requirements
- Desktop: niri, Noctalia, `xwayland-satellite`, `playerctl`, WirePlumber (`wpctl`)
- Terminal: Alacritty, zsh, Neovim, `eza`
- [oh-my-zsh](https://ohmyz.sh) in `~/.oh-my-zsh`, with the plugins `zsh-syntax-highlighting`
  and `zsh-autosuggestions`
- Neovim tooling: `git`, `gcc`, `tree-sitter`, `ripgrep`, Node.js, `wl-clipboard`
- Fonts: JetBrainsMono Nerd Font, Inter
- GNU Stow >= 2.4
- Optional:
  - `starship` (prompt)
  - `fcitx5` (input method)
  - Steam and Discord (opened at startup)
  - `rclone` (used by the `backup-sync` function)

## Layout
- `dot-*` — linked into `$HOME` by GNU Stow (`dot-` becomes `.`).
- `assets/` — images for this README, ignored by Stow (`.stow-local-ignore`).

## Usage
1. Clone the repository: `git clone -b niri https://github.com/joaovicdsantos/dotfiles.git ~/dotfiles`
2. Run `cd ~/dotfiles && stow --dotfiles --no-folding .`
3. Make your own changes.
