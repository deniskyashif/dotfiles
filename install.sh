#!/usr/bin/env bash
# Idempotent: safe to re-run. Existing files are backed up as <file>.bak.
# Supports macOS (Homebrew), Debian/Ubuntu Linux, and WSL (Ubuntu/Debian).
# Each section explains what it will do and asks for confirmation first.
# Pass -y/--yes to skip the prompts and run everything.
set -euo pipefail

ASSUME_YES=0
case "${1:-}" in
  -y|--yes) ASSUME_YES=1 ;;
  "") ;;
  *) echo "Usage: $0 [-y|--yes]"; exit 1 ;;
esac

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"
IS_WSL=0
if [ "$OS" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null; then
  IS_WSL=1
fi

# confirm <explanation>: print what the section does, ask y/N. Returns 0 on yes.
confirm() {
  echo "$1"
  if [ "$ASSUME_YES" = 1 ]; then
    return 0
  fi
  local reply=""
  if [ -r /dev/tty ]; then
    read -r -p "Proceed? [y/N] " reply < /dev/tty || true
  else
    echo "No terminal available for confirmation; skipping (use --yes to run unattended)."
  fi
  case "$reply" in
    [yY]|[yY][eE][sS]) return 0 ;;
    *) echo "skipped"; return 1 ;;
  esac
}

link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    echo "ok       $dest"
    return
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mv "$dest" "$dest.bak"
    echo "backup   $dest -> $dest.bak"
  fi
  ln -s "$src" "$dest"
  echo "linked   $dest"
}

DICT_DIR=""
[ "$OS" = "Darwin" ] && DICT_DIR="$HOME/Library/Spelling"
echo "== Platform: $OS$([ "$IS_WSL" = 1 ] && echo " (WSL)") =="

echo
echo "== Packages =="
if [ "$OS" = "Darwin" ]; then
  if confirm "Runs 'brew bundle' on the Brewfile: taps d12frosted/emacs-plus and installs git, hunspell, pandoc, zplug, nvm and emacs-plus@30 (the Emacs build can take a while). Requires Homebrew."; then
    command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }
    brew bundle --file="$REPO/Brewfile"
  fi
elif command -v apt-get >/dev/null; then
  PKGS="git curl zsh emacs hunspell hunspell-en-us pandoc fonts-firacode build-essential"
  # wslu provides wslview, used to open the markdown preview in the Windows browser.
  [ "$IS_WSL" = 1 ] && PKGS="$PKGS wslu"
  if confirm "Runs 'sudo apt-get update' and 'sudo apt-get install -y $PKGS'."; then
    sudo apt-get update
    sudo apt-get install -y $PKGS
  fi
else
  echo "Unsupported platform: install git, curl, zsh, emacs (28+), hunspell + en_US dict, pandoc manually."
fi

if command -v emacs >/dev/null; then
  EMACS_MAJOR="$(emacs --version | head -1 | grep -Eo '[0-9]+' | head -1)"
  if [ "${EMACS_MAJOR:-0}" -lt 28 ]; then
    echo "WARNING: Emacs $EMACS_MAJOR found; Spacemacs needs 28+. Install a newer one (e.g. the emacs-snapshot PPA or build from source)."
  fi
fi

echo
echo "== Hunspell dictionary =="
if [ -n "$DICT_DIR" ]; then
  if confirm "Downloads en_US.aff and en_US.dic from the LibreOffice dictionaries repo into $DICT_DIR (existing files are kept)."; then
    mkdir -p "$DICT_DIR"
    for f in en_US.aff en_US.dic; do
      [ -s "$DICT_DIR/$f" ] || curl -fsSL -o "$DICT_DIR/$f" \
        "https://cgit.freedesktop.org/libreoffice/dictionaries/plain/en/$f"
    done
    echo "ok       $DICT_DIR"
  fi
else
  echo "ok       provided by the hunspell-en-us package"
fi

echo
echo "== Spacemacs =="
if [ -d "$HOME/.emacs.d" ]; then
  echo "ok       ~/.emacs.d exists"
elif confirm "Clones https://github.com/syl20bnr/spacemacs into ~/.emacs.d."; then
  git clone https://github.com/syl20bnr/spacemacs "$HOME/.emacs.d"
fi

echo
echo "== oh-my-zsh =="
if [ -d "$HOME/.oh-my-zsh" ]; then
  echo "ok       ~/.oh-my-zsh exists"
elif confirm "Downloads and runs the oh-my-zsh installer from raw.githubusercontent.com (it won't start zsh or overwrite your .zshrc)."; then
  RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

if [ "$OS" = "Linux" ]; then
  echo
  echo "== zplug / nvm (Linux only; macOS gets them from the Brewfile) =="
  if [ -d "$HOME/.zplug" ] && [ -d "$HOME/.nvm" ]; then
    echo "ok       ~/.zplug and ~/.nvm exist"
  elif confirm "Clones zplug into ~/.zplug and nvm into ~/.nvm (only the ones that are missing)."; then
    [ -d "$HOME/.zplug" ] || git clone https://github.com/zplug/zplug "$HOME/.zplug"
    [ -d "$HOME/.nvm" ] || git clone https://github.com/nvm-sh/nvm "$HOME/.nvm"
  fi
fi

echo
echo "== Machine-specific git config =="
if [ -e "$HOME/.gitconfig.local" ]; then
  echo "ok       ~/.gitconfig.local exists (left untouched)"
elif confirm "Creates ~/.gitconfig.local with a credential helper suited to this machine (osxkeychain on macOS, Git Credential Manager on WSL if found, otherwise 'store')."; then
  if [ "$OS" = "Darwin" ]; then
    printf '[credential]\n    helper = osxkeychain\n' > "$HOME/.gitconfig.local"
  elif [ "$IS_WSL" = 1 ]; then
    GCM="/mnt/c/Program Files/Git/mingw64/bin/git-credential-manager.exe"
    if [ -x "$GCM" ]; then
      printf '[credential]\n    helper = "%s"\n' "$GCM" > "$HOME/.gitconfig.local"
    else
      printf '[credential]\n    helper = store\n' > "$HOME/.gitconfig.local"
      echo "note     Git for Windows credential manager not found; using 'store' helper"
    fi
  else
    printf '[credential]\n    helper = store\n' > "$HOME/.gitconfig.local"
  fi
  echo "created  ~/.gitconfig.local"
fi

echo
echo "== Linking dotfiles =="
if confirm "Symlinks ~/.spacemacs, ~/.config/markdown-preview/header.html, ~/.gitconfig and ~/.zshrc to files in this repo. Existing files are renamed to <file>.bak first."; then
  link "$REPO/spacemacs/.spacemacs"           "$HOME/.spacemacs"
  link "$REPO/markdown-preview/header.html"   "$HOME/.config/markdown-preview/header.html"
  link "$REPO/git/.gitconfig"                 "$HOME/.gitconfig"
  link "$REPO/zsh/.zshrc"                     "$HOME/.zshrc"
fi

echo
echo "== authinfo =="
if [ -e "$HOME/.authinfo" ]; then
  echo "ok       ~/.authinfo exists (left untouched)"
elif confirm "Copies authinfo/.authinfo.example to ~/.authinfo (chmod 600). You then need to edit it and set your real API key."; then
  cp "$REPO/authinfo/.authinfo.example" "$HOME/.authinfo"
  chmod 600 "$HOME/.authinfo"
  echo "created  ~/.authinfo from template -- edit it and set your real API key"
fi

if [ "$OS" = "Linux" ] && [ "${SHELL##*/}" != "zsh" ]; then
  echo "note     run 'chsh -s $(command -v zsh)' to make zsh your default shell"
fi

cat <<'EOF'

Done. Manual steps:
  - Put your real gptel/Azure key into ~/.authinfo (the repo only has a template).
  - Start Emacs; Spacemacs installs its packages on first launch.
  - Open a new shell (zplug will offer to install plugins).
EOF
