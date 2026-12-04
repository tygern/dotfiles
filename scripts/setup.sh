#!/bin/bash

set -e

DOTFILES_DIR=$(cd "$(dirname "$0")/.." && pwd)

step() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }

if [[ $# -ne 1 ]]; then
    echo "Usage: setup.sh <machine-name>"
    exit 1
fi
NEW_NAME="$1"

# --- Preflight ---

step "Checking Homebrew"
if ! command -v brew &>/dev/null; then
    printf "\033[0;31mHomebrew is not installed.\033[0m\n"
    echo "Install it at https://brew.sh, then re-run this script."
    exit 1
fi

# --- Machine name ---

step "Setting machine name"
sudo scutil --set HostName "$NEW_NAME"
sudo scutil --set LocalHostName "$NEW_NAME"
sudo scutil --set ComputerName "$NEW_NAME"
echo "Machine name set to: $NEW_NAME"

# --- Homebrew packages ---

step "Installing Homebrew packages"
brew analytics off
brew bundle --file "$DOTFILES_DIR/Brewfile"
brew bundle check --file "$DOTFILES_DIR/Brewfile"

# --- Rex ---

step "Installing Rex"
if [[ -d /Applications/Rex.app ]]; then
    echo "Rex is already installed."
else
    rex_tmp=$(mktemp -d)
    curl -fL -o "$rex_tmp/rex.dmg" https://blob.superlogical.com/download/rex-app/stable/latest.dmg
    mkdir "$rex_tmp/mnt"
    diskutil image attach --mountOptions nobrowse --readOnly --mountPoint "$rex_tmp/mnt" "$rex_tmp/rex.dmg"
    cp -R "$rex_tmp/mnt/Rex.app" /Applications/
    diskutil eject "$rex_tmp/mnt"
    rm -rf "$rex_tmp"
fi

# --- Git identity ---

step "Configuring Git identity"
for field in name email; do
    value=$(git config --global --includes --get "user.$field" || true)
    [[ -n "${value//[[:space:]]/}" ]] && continue
    while [[ -z "${value//[[:space:]]/}" ]]; do
        read -r -p "Git commit $field: " value
    done
    git config --global "user.$field" "$value"
done

# --- Dotfiles ---

step "Copying dotfiles"
cp "$DOTFILES_DIR/config/.zshrc" ~/.zshrc
mkdir -p ~/.config/zed
cp "$DOTFILES_DIR/config/zed-settings.json" ~/.config/zed/settings.json
cp "$DOTFILES_DIR/config/ghw.zsh" ~/.config/ghw.zsh
cp "$DOTFILES_DIR/config/doc.zsh" ~/.config/doc.zsh
cp "$DOTFILES_DIR/config/book.zsh" ~/.config/book.zsh

# --- System preferences ---

step "Configuring system preferences"

# Rex: 15 pt terminal font and left-side toolbar
defaults write com.superlogical.rex 'Workspace.terminalFontPointSize' -float 15
defaults write com.superlogical.rex 'Workspace.tabStyle' -string vertical
defaults write com.superlogical.rex 'Workspace.sidebarPosition' -string left

# Dock: auto-hide
defaults write com.apple.dock autohide -bool true

# Dock: remove all items except Finder and Trash, add Downloads
dockutil --remove all --no-restart
dockutil --add ~/Downloads --view fan --display folder --no-restart

# Dock: hot corners and quick corners (all off)
defaults write com.apple.dock wvous-tl-corner -int 0
defaults write com.apple.dock wvous-tr-corner -int 0
defaults write com.apple.dock wvous-bl-corner -int 0
defaults write com.apple.dock wvous-br-corner -int 0
defaults write com.apple.dock wvous-tl-modifier -int 0
defaults write com.apple.dock wvous-tr-modifier -int 0
defaults write com.apple.dock wvous-bl-modifier -int 0
defaults write com.apple.dock wvous-br-modifier -int 0
killall Dock

# Keyboard: use F-keys as standard function keys
defaults write NSGlobalDomain com.apple.keyboard.fnState -bool true

# Keyboard: fastest key repeat and shortest delay
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Sound: disable UI sound effects
defaults write com.apple.systemsound "com.apple.sound.uiaudio.enabled" -int 0

# Desktop: hide widgets
defaults write com.apple.WindowManager StandardHideWidgets -int 1

# Menu bar: show Sound in Control Center
defaults write com.apple.controlcenter "NSStatusItem Visible Sound" -bool true
killall ControlCenter

# --- Manual steps ---

echo
cat "$DOTFILES_DIR/manual-steps.txt"
