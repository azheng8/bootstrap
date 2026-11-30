# bootstrap

One-command machine setup across **macOS**, **CachyOS Linux**, and **Windows 11**.

## macOS (Nix-darwin + Home Manager)

Recommended (preserves standard input for interactive prompts):
```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/azheng8/bootstrap/main/bootstrap.sh)"
```

Alternatively (piped):
```sh
curl -fsSL https://raw.githubusercontent.com/azheng8/bootstrap/main/bootstrap.sh | bash
```

Installs Xcode CLT, Homebrew, 1Password, Chrome, Alfred, Ghostty, AeroSpace, `gh`, `just`, Determinate Nix, clones [azheng8/dotfiles](https://github.com/azheng8/dotfiles), and runs `nix-darwin` + `just secrets` + `just post-setup`.

---

## CachyOS Linux (Determinate Nix + Home Manager)

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/azheng8/bootstrap/main/bootstrap-cachyos.sh)"
```

Installs OS/GUI packages via `pacman`/`paru` (`1password`, `1password-cli`, `ghostty`, `google-chrome`, `firefox`, `steam`, `discord`, `obsidian`, `vlc`, Nerd Fonts), installs Determinate Nix, clones [azheng8/dotfiles](https://github.com/azheng8/dotfiles), and applies `homeConfigurations."cachyos"` via `just nix-bootstrap-cachyos`.

---

## Windows 11 (Dual-Boot PC — no Nix)

From PowerShell:
```powershell
irm https://raw.githubusercontent.com/azheng8/bootstrap/main/windows/bootstrap.ps1 | iex
```

Installs core apps via `winget` (1Password, Chrome, Firefox, Steam, Discord, Git, Windows Terminal, Obsidian, VLC), applies Explorer/dark mode tweaks, and sets `RealTimeIsUniversal=1` (when run elevated) so the hardware clock stays synced with CachyOS.

You can also import the package manifest directly from a cloned repo:
```powershell
winget import -i windows\winget.json --accept-package-agreements --accept-source-agreements
```
