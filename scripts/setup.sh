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
brew bundle check --no-upgrade --file "$DOTFILES_DIR/Brewfile"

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

# Disable Terminal's man-page Services (Cmd-Shift-M and Cmd-Shift-A).
for service in 'Open man Page in Terminal - openManPage' 'Search man Page Index in Terminal - searchManPages'; do
    defaults write pbs NSServicesStatus -dict-add "com.apple.Terminal - $service" '<dict>
        <key>enabled_context_menu</key><false/>
        <key>enabled_services_menu</key><false/>
        <key>presentation_modes</key><dict><key>ContextMenu</key><false/><key>ServicesMenu</key><false/></dict>
    </dict>'
done

# Window tiling: merge only these three native shortcuts, preserving all others.
set_window_shortcut() {
    local id=$1 character=$2 keycode=$3 modifiers=$4
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$id" "
        <dict><key>enabled</key><true/><key>value</key><dict>
            <key>type</key><string>standard</string>
            <key>parameters</key><array><integer>$character</integer><integer>$keycode</integer><integer>$modifiers</integer></array>
        </dict></dict>"
}
# macOS includes the function-key bit for arrows; no extra Fn press is needed.
set_window_shortcut 240 65535 123 10223616  # Tile Left Half:  Ctrl-Opt-Cmd-Left
set_window_shortcut 241 65535 124 10223616  # Tile Right Half: Ctrl-Opt-Cmd-Right
set_window_shortcut 237   109  46  1835008  # Fill:            Ctrl-Opt-Cmd-M

# Sound: disable UI sound effects
defaults write com.apple.systemsound "com.apple.sound.uiaudio.enabled" -int 0

# Desktop: hide widgets
defaults write com.apple.WindowManager StandardHideWidgets -int 1

# Menu bar: show Sound in Control Center
defaults write com.apple.controlcenter "NSStatusItem Visible Sound" -bool true
killall ControlCenter

# --- Sign in to services ---

step "Signing in to GitHub"
if gh auth status &>/dev/null; then
    echo "Already signed in."
else
    echo "Follow the prompts to upload an existing SSH key or generate a new one."
    gh auth login --git-protocol ssh
fi
# The bootstrap clones over HTTPS before an SSH key exists; push over SSH from now on.
git -C "$DOTFILES_DIR" remote set-url origin git@github.com:tygern/dotfiles.git

step "Installing Quota Monitor"
if [[ -e ~/Applications/"Quota Monitor.app" || -e "/Applications/Quota Monitor.app" ]]; then
    echo "Already installed."
else
    (src=$(mktemp -d) && trap 'rm -rf "$src"' EXIT && git clone --quiet --depth 1 --branch main git@github.com:initialcapacity/quota-monitor.git "$src" && /bin/bash "$src/install.sh")
    echo "Sign in with claude or codex, then choose Refresh in Quota Monitor."
fi

# --- Manual steps ---

echo
cat "$DOTFILES_DIR/manual-steps.txt"

echo
read -r -p "Log out now? [y/N] " answer
if [[ $answer =~ ^[Yy]$ ]]; then
    osascript -e 'tell application "System Events" to log out'
fi
