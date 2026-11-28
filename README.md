# Machine setup

## Before running the script

1. Sign in to work account
1. Sign in to iCloud
1. Install command line tools
   ```shell
   xcode-select --install
   ```
1. Install [Homebrew](https://brew.sh/)
   ```shell
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
   Follow the installer’s “Next steps” to add Homebrew to your shell, then run
   `brew --version` in the terminal you’ll use for setup.
1. Clone this repo
   ```shell
   mkdir -p ~/workspace
   git clone https://github.com/tygern/dotfiles.git ~/workspace/dotfiles
   ```

## Run the script

Replace `studio-mini` with your machine name.

```shell
cd ~/workspace/dotfiles
./scripts/setup.sh studio-mini
```

The script prompts for your password when needed and asks for a Git commit name
or email if either is missing from your global Git configuration.

## After running the script

The script prints the [remaining manual steps](manual-steps.txt) when it finishes.

## Headless setup

For headless machines, run the headless script after the main setup:

```shell
./scripts/headless.sh
```

The script prints the [remaining manual steps](headless-steps.txt) when it finishes.
