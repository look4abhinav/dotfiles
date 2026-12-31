# dotfiles

Minimal Arch Linux dotfiles managed with GNU Stow for a Hyprland desktop (`pc`) and headless Linux hosts (`server`).

## Desktop Stack (`pc`)
- **Compositor:** Hyprland (Lua config in `.config/hypr/`), Tokyo Night borders, `Bibata-Modern-Ice` cursor (`24px`).
- **Shell:** Lean custom Quickshell (`.config/quickshell/`, 36 files, zero Python daemons) with notched top island, anchored smoked-glass popovers, PipeWire audio/mic controls, Wi-Fi/BT/battery rings, clipboard history (`SUPER+V`), screenshot/annotate/OCR (`SUPER+SHIFT+S` / `Print`), and color picker (`SUPER+SHIFT+C`).
- **Greeter & Boot:** Staged gunmetal Quickshell greeter (`system/etc/greetd/`) and gunmetal GRUB theme (`system/usr/share/grub/themes/gunmetal/`).
- **Apps:** Ghostty (`TokyoNight`), Neovim (`tokyonight-night`), Yazi (inherits terminal ANSI colors), btop (`tokyo-night`), Signal (`SUPER+M`), Nautilus (`SUPER+E`), Zen Browser (`SUPER+B`), Herdr (`SUPER+SHIFT+H`).

## Deployment
```bash
git clone https://github.com/look4abhinav/dotfiles.git ~/dotfiles
cd ~/dotfiles
stow --restow --no-folding --target="$HOME" .
```

## Optional Local Secrets
```bash
cp .config/hypr/.env.example .config/hypr/.env
chmod 600 .config/hypr/.env
```
Do not commit `.env`. Voice dictation (`SUPER+R`) expects `~/.config/hypr/custom/hyprvoice.sh`.
