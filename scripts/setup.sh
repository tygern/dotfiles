#!/bin/bash

set -e

DOTFILES_DIR=$(cd "$(dirname "$0")/.." && pwd)

step() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }

install_rex() (
    if [[ -d /Applications/Rex.app ]]; then
        echo "Rex is already installed."
        return 0
    fi

    # Stage on the destination volume so the final rename is atomic.
    stage=$(mktemp -d /Applications/.rex-install.XXXXXX)
    cleanup() {
        if [[ -d "$stage/mnt" ]] && ! diskutil eject "$stage/mnt"; then
            echo "Could not eject the Rex image; leaving $stage for manual cleanup." >&2
            exit 1
        fi
        rm -rf "$stage"
    }
    trap cleanup EXIT
    trap 'exit 1' HUP INT TERM

    curl -fL -o "$stage/rex.dmg" https://blob.superlogical.com/download/rex-app/stable/latest.dmg
    diskutil image attach --mountOptions nobrowse --readOnly --mountPoint "$stage/mnt" "$stage/rex.dmg"
    ditto "$stage/mnt/Rex.app" "$stage/Rex.app"
    # Require Superlogical's Developer ID Application signature.
    codesign --verify --deep --strict -R='anchor apple generic and identifier "com.superlogical.rex"
        and certificate 1[field.1.2.840.113635.100.6.2.6] exists
        and certificate leaf[field.1.2.840.113635.100.6.1.13] exists
        and certificate leaf[subject.OU] = "AG92C3PT77"' "$stage/Rex.app"
    mv "$stage/Rex.app" /Applications/
)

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
install_rex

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

# --- Manual steps ---

echo
cat "$DOTFILES_DIR/manual-steps.txt"
