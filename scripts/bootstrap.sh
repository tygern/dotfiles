#!/bin/bash
#
# Bootstrap a new Mac: Command Line Tools, Homebrew, this repo, then setup.sh.
#
#   curl -fsSL https://raw.githubusercontent.com/tygern/dotfiles/main/scripts/bootstrap.sh | bash -s <machine-name>

set -e

# Wrapped in a function so bash reads the whole script before running any of it.
# Under `curl | bash`, stdin is the script, so prompts read from /dev/tty.
main() {
    DOTFILES_DIR=~/workspace/dotfiles

    step() { printf "\n\033[1;32m==> %s\033[0m\n" "$1"; }

    NEW_NAME="$1"
    while [[ -z "${NEW_NAME//[[:space:]]/}" ]]; do
        read -r -p "Machine name: " NEW_NAME < /dev/tty
    done

    # --- Sudo ---

    step "Requesting administrator access"
    sudo -v < /dev/tty
    while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
    SUDO_PID=$!
    trap 'kill "$SUDO_PID" 2>/dev/null' EXIT

    # --- Command Line Tools ---

    step "Checking Command Line Tools"
    if ! xcode-select -p &>/dev/null; then
        xcode-select --install
        echo "Click Install in the dialog. Waiting for Command Line Tools..."
        until xcode-select -p &>/dev/null && [[ -x "$(xcode-select -p)/usr/bin/git" ]]; do
            sleep 5
        done
    fi
    echo "Command Line Tools installed at $(xcode-select -p)"

    # --- Homebrew ---

    step "Checking Homebrew"
    if [[ -x /opt/homebrew/bin/brew ]]; then
        BREW=/opt/homebrew/bin/brew
    elif [[ -x /usr/local/bin/brew ]]; then
        BREW=/usr/local/bin/brew
    else
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        if [[ -x /opt/homebrew/bin/brew ]]; then
            BREW=/opt/homebrew/bin/brew
        else
            BREW=/usr/local/bin/brew
        fi
    fi
    eval "$("$BREW" shellenv)"
    # setup.sh overwrites ~/.zshrc, so load Homebrew from ~/.zprofile.
    if ! grep -qs 'brew shellenv' ~/.zprofile; then
        printf '\neval "$(%s shellenv)"\n' "$BREW" >> ~/.zprofile
    fi
    brew --version

    # --- Dotfiles repo ---

    step "Cloning dotfiles"
    if [[ -d "$DOTFILES_DIR/.git" ]]; then
        git -C "$DOTFILES_DIR" pull --ff-only || echo "Could not fast-forward; using the existing checkout."
    else
        mkdir -p ~/workspace
        git clone https://github.com/tygern/dotfiles.git "$DOTFILES_DIR"
    fi

    # --- Setup ---

    "$DOTFILES_DIR/scripts/setup.sh" "$NEW_NAME" < /dev/tty
}

main "$@"
