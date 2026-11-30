#!/usr/bin/env bash
# bootstrap-cachyos.sh — CachyOS Linux (KDE/Wayland/DE-agnostic) to Determinate Nix + Home Manager
#
# Usage (from a fresh CachyOS install):
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/azheng8/bootstrap/main/bootstrap-cachyos.sh)"
#
# What this does:
#   1. Installs OS/GUI apps & fonts via paru/pacman (1Password, Chrome, Firefox, Steam, Discord, Ghostty, etc.)
#   2. Installs Determinate Nix
#   3. Authenticates GitHub CLI (HTTPS) and clones azheng8/dotfiles
#   4. Sets up Oh-My-Zsh + Powerlevel10k + plugins
#   5. Runs `just nix-bootstrap-cachyos` + `just post-setup`
#   6. Prompts to set zsh as default shell and finish 1Password CLI/SSH agent toggles

set -euo pipefail

has_tty() {
    ( exec 3< /dev/tty ) 2>/dev/null
}

prompt_read() {
    if has_tty; then
        read "$@" < /dev/tty
    elif [[ -t 0 ]]; then
        read "$@"
    else
        return 1
    fi
}

echo "=== CachyOS Nix Bootstrap ==="
echo ""

if ! command -v pacman &>/dev/null; then
    echo "Error: pacman not found. This script is intended for CachyOS / Arch Linux." >&2
    exit 1
fi

# --- Ensure paru (AUR helper, preinstalled on CachyOS) ---
if ! command -v paru &>/dev/null; then
    echo "[..] Installing base-devel and paru..."
    sudo pacman -S --needed --noconfirm base-devel git
    TMP_PARU="$(mktemp -d)"
    git clone https://aur.archlinux.org/paru-bin.git "$TMP_PARU/paru-bin"
    (cd "$TMP_PARU/paru-bin" && makepkg -si --noconfirm)
    rm -rf "$TMP_PARU"
else
    echo "[ok] paru already installed"
fi

# --- Import 1Password PGP key so AUR install succeeds non-interactively ---
echo "[..] Ensuring 1Password PGP signing key is imported..."
curl -fsSL https://downloads.1password.com/linux/keys/1password.asc | gpg --import 2>/dev/null || true

# --- Install OS packages, fonts & shared GUI apps ---
echo "[..] Installing CachyOS packages and shared desktop apps..."
REPO_PKGS=(
    git
    just
    zsh
    curl
    github-cli
    ghostty
    opencode
    ttf-go-nerd
    ttf-meslo-nerd
    ttf-nerd-fonts-symbols
    firefox
    discord
    obsidian
    vlc
)

sudo pacman -Syu --needed --noconfirm "${REPO_PKGS[@]}"
sudo pacman -S --needed --noconfirm steam || echo "[warn] steam install skipped (check that [multilib] is enabled in /etc/pacman.conf)"

echo "[..] Installing 1Password & 1Password CLI from AUR..."
paru -S --needed --noconfirm 1password 1password-cli

echo "[..] Installing Google Chrome from AUR..."
paru -S --needed --noconfirm google-chrome || echo "[warn] google-chrome install failed; you can retry: paru -S google-chrome"

# --- 1Password setup (manual, before gh auth so logins/2FA are ready) ---
echo ""
echo "================================================"
echo "  1Password setup required (manual)"
echo "================================================"
echo ""
echo "  1. Sign in to your 1Password account(s)"
echo "  2. Settings -> General -> enable 'Start 1Password at login'"
echo "  3. Settings -> Developer -> enable 'Integrate with 1Password CLI'"
echo "  4. Settings -> Developer -> enable 'Use the SSH agent'"
echo ""
if command -v 1password &>/dev/null; then
    nohup 1password >/dev/null 2>&1 &
fi
prompt_read -p "  Press enter when done... " || true

# --- Determinate Nix ---
echo ""
if [[ -f "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh" ]]; then
    # shellcheck disable=SC1091
    . "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh"
fi
if ! command -v nix &>/dev/null && [[ ! -x "/nix/var/nix/profiles/default/bin/nix" ]]; then
    echo "[..] Installing Nix via Determinate Systems installer..."
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install --no-confirm
    if [[ -f "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh" ]]; then
        # shellcheck disable=SC1091
        . "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh"
    fi
else
    echo "[ok] Nix is already installed"
fi

# --- GitHub auth (HTTPS) ---
echo ""
if gh auth status &>/dev/null; then
    echo "[ok] GitHub CLI already authenticated"
else
    echo "[..] Setting up GitHub authentication (HTTPS)..."
    echo "     Tip: approve the device code at https://github.com/login/device on your phone or browser."
    if has_tty && [[ ! -t 0 ]]; then
        gh auth login --git-protocol https --web < /dev/tty
    else
        gh auth login --git-protocol https --web
    fi
fi
gh auth setup-git 2>/dev/null || true

# --- Clone dotfiles ---
echo ""
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if ! grep -q "^github.com " "$HOME/.ssh/known_hosts" 2>/dev/null; then
    ssh-keyscan -t ed25519,rsa,ecdsa github.com >> "$HOME/.ssh/known_hosts" 2>/dev/null || true
fi

DOTFILES="$HOME/code/azheng8/dotfiles"
mkdir -p "$HOME/code/azheng8"
if [[ -d "$DOTFILES/.git" ]]; then
    echo "[ok] $DOTFILES already exists, pulling latest..."
    git -C "$DOTFILES" reset --quiet -- flake.lock 2>/dev/null || true
    git -C "$DOTFILES" pull --autostash
else
    rm -rf "$DOTFILES"
    echo "[..] Cloning dotfiles (HTTPS via gh)..."
    git clone https://github.com/azheng8/dotfiles.git "$DOTFILES" || gh repo clone azheng8/dotfiles "$DOTFILES"
fi

# --- Oh-My-Zsh & Home Manager bootstrap ---
echo ""
echo "[..] Setting up Oh-My-Zsh & plugins..."
cd "$DOTFILES"
just setup-omz

echo ""
echo "[..] Applying Home Manager CachyOS profile..."
just nix-bootstrap-cachyos

echo ""
echo "[..] Running post-setup & doctor..."
just post-setup

# --- Default shell ---
ZSH_PATH="$(command -v zsh)"
if [[ "${SHELL:-}" != "$ZSH_PATH" ]]; then
    echo ""
    echo "[..] Setting default shell to $ZSH_PATH..."
    chsh -s "$ZSH_PATH" || echo "[warn] Could not change shell automatically; run: chsh -s $ZSH_PATH"
fi

# --- 1Password final check ---
echo ""
echo "================================================"
echo "  CachyOS Bootstrap Complete!"
echo "================================================"
echo ""
echo "  Tip: take a Btrfs/Snapper snapshot now so you never need to reinstall:"
echo "    sudo snapper -c root create --description 'post-bootstrap baseline'"
echo ""
echo "  Start your new shell with:"
echo "    exec zsh"
echo ""
