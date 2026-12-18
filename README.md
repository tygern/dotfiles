# Machine setup

## Quick start

After signing in to your work account and iCloud, run this in Terminal.
Replace `studio-mini` with your machine name.

```shell
curl -fsSL https://raw.githubusercontent.com/tygern/dotfiles/main/scripts/bootstrap.sh | bash -s studio-mini
```

The script installs the command line tools (click Install when the dialog
appears), Homebrew, and this repo, then runs the setup script. It is safe to
rerun. To set up by hand instead, follow the steps below.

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
or email if either is missing from your global Git configuration. It then signs
in to GitHub and installs Quota Monitor, skipping either if already done.

## After running the script

The script prints the [remaining manual steps](manual-steps.txt) when it finishes
and offers to log out.

## Headless setup

For headless machines, run the headless script after the main setup:

```shell
./scripts/headless.sh
```

The script prints the [remaining manual steps](headless-steps.txt) when it finishes.
