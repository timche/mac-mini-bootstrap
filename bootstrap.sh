#!/bin/bash

# The first command a fresh Mac runs. It only gets as far as cloning the private
# repository and hands over to its setup.sh, so everything else belongs there.
#
# Safe to re-run: an existing clone is pulled.

set -euo pipefail

repo_url="${MAC_MINI_REPO:-https://github.com/timche/mac-mini.git}"
target="${MAC_MINI_DIR:-$HOME/.mac-mini}"
homebrew_install=https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh

if [ "$(uname -s)" != Darwin ] || [ "$(uname -m)" != arm64 ]; then
  echo "This is for an Apple Silicon Mac, not $(uname -s) on $(uname -m)." >&2
  exit 1
fi

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as the account the Mac is for, an administrator, not as root:" >&2
  echo "Homebrew refuses root, and everything else lands in \$HOME." >&2
  exit 1
fi

# Under `curl | bash` stdin is the pipe, so whatever asks something gets the terminal.
# By its device name first: Bun, which claude runs on, fails with "EINVAL, kqueue" on a
# stdin of /dev/tty.
terminal="/dev/$(ps -o tty= -p $$ 2>/dev/null | tr -d ' ')"
if [ ! -c "$terminal" ] || ! (exec <"$terminal") 2>/dev/null; then
  terminal=/dev/tty
  (exec <"$terminal") 2>/dev/null || terminal=""
fi

# NONINTERACTIVE keeps the installer on softwareupdate for the command line tools; its
# fallback opens a dialog nobody sees. But in this mode it never prompts for sudo, so the
# password is asked for first.
if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
  echo "Installing Homebrew, and the Xcode command line tools with it."
  sudo -n true 2>/dev/null || sudo -v
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL "$homebrew_install")"
fi

# Skipped when brew is already on PATH: prepending the prefix again would override an
# order somebody chose.
if ! command -v brew >/dev/null 2>&1; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Any other URL, such as a local clone in a test, needs no login.
case "$repo_url" in
  https://github.com/*)
    command -v gh >/dev/null 2>&1 || brew install gh

    if ! gh auth status --hostname github.com >/dev/null 2>&1; then
      if [ -z "$terminal" ]; then
        echo "The repository is private and there is no terminal to log in to GitHub at." >&2
        exit 1
      fi

      echo
      echo "Logging in to GitHub. Open the URL on another machine and enter the code."
      echo

      # --insecure-storage, because the login keychain can be locked over SSH. The scope
      # is for registering the commit-signing key, which would otherwise need a second
      # login.
      gh auth login --hostname github.com --git-protocol https --web \
        --insecure-storage --scopes write:ssh_signing_key <"$terminal"
    fi
    ;;
esac

# A fresh Mac has no .gitconfig yet to name gh as the credential helper. The empty value
# first drops the keychain helper Apple's git comes with.
git_with_login() {
  GIT_TERMINAL_PROMPT=0 git -c credential.helper= \
    -c credential.https://github.com.helper='!gh auth git-credential' "$@"
}

if [ -d "$target/.git" ]; then
  # The clone can hold unpushed work that refuses a fast-forward, and the commit that is
  # checked out still sets the Mac up.
  if ! git_with_login -C "$target" pull --ff-only; then
    echo "warning: could not update $target, so this run uses the commit already" >&2
    echo "checked out. 'git -C $target status' says why." >&2
  fi
elif ! git_with_login clone "$repo_url" "$target"; then
  echo "Could not clone $repo_url. If it says \"not found\", the GitHub account has no" >&2
  echo "access to it: 'gh auth status' shows which one is logged in." >&2
  exit 1
fi

if [ -n "$terminal" ]; then
  exec "$target/setup.sh" <"$terminal"
fi
exec "$target/setup.sh"
