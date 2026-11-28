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

# --- Dotfiles ---

step "Copying dotfiles"
cp "$DOTFILES_DIR/config/.zshrc" ~/.zshrc
mkdir -p ~/Library/Application\ Support/Rectangle
cp "$DOTFILES_DIR/config/RectangleConfig.json" ~/Library/Application\ Support/Rectangle/RectangleConfig.json
mkdir -p ~/.config/zed
cp "$DOTFILES_DIR/config/zed-settings.json" ~/.config/zed/settings.json
cp "$DOTFILES_DIR/config/ghw.zsh" ~/.config/ghw.zsh
cp "$DOTFILES_DIR/config/doc.zsh" ~/.config/doc.zsh
cp "$DOTFILES_DIR/config/book.zsh" ~/.config/book.zsh

# --- System preferences ---

step "Configuring system preferences"

# Rex: terminal font size in points
defaults write com.superlogical.rex 'Workspace.terminalFontPointSize' -float 15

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

# --- SSH key ---

step "Generating SSH key"
if [[ ! -f ~/.ssh/id_rsa ]]; then
    ssh-keygen -q -N "" -f ~/.ssh/id_rsa
fi
pbcopy < ~/.ssh/id_rsa.pub

# --- Manual steps ---

cat <<'EOF'

============================================
  Remaining manual steps:
============================================

  1. Finder: add Home and ~/workspace to sidebar, remove Recents, Shared, and Documents
  2. Keyboard: remove Cmd-Shift-A and Cmd-Shift-M shortcuts
     (System Settings > Keyboard > Keyboard Shortcuts)
  3. Paste SSH public key (already in clipboard) into GitHub: https://github.com/settings/keys
  4. Install Quota Monitor after registering the SSH key:
     (src=$(mktemp -d) && trap 'rm -rf "$src"' EXIT && git clone --quiet --depth 1 --branch main git@github.com:initialcapacity/quota-monitor.git "$src" && /bin/bash "$src/install.sh")
     Sign in with claude or codex, then choose Refresh in Quota Monitor.
  5. Install Rex from the private beta download.
  6. Sign in to Cloudflare with cf auth login.
  7. JetBrains settings:
       - Editor font size 15
       - Tab limit 4
       - Disable parameter name hints
       - Remove status bar and navigation bar
  8. Log out for the system preferences changes to take effect

EOF
