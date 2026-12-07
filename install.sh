#!/usr/bin/env bash
# Idempotent: safe to re-run. Existing files are backed up as <file>.bak.
# Supports macOS (Homebrew), Debian/Ubuntu Linux, and WSL (Ubuntu/Debian).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"
IS_WSL=0
if [ "$OS" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null; then
  IS_WSL=1
fi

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
echo "== Platform: $OS$([ "$IS_WSL" = 1 ] && echo " (WSL)") =="

echo "== Packages =="
if [ "$OS" = "Darwin" ]; then
  command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }
  brew bundle --file="$REPO/Brewfile"
  DICT_DIR="$HOME/Library/Spelling"
elif command -v apt-get >/dev/null; then
  PKGS="git curl zsh emacs hunspell hunspell-en-us pandoc fonts-firacode build-essential"
  # wslu provides wslview, used to open the markdown preview in the Windows browser.
  [ "$IS_WSL" = 1 ] && PKGS="$PKGS wslu"
  sudo apt-get update
  sudo apt-get install -y $PKGS
else
  echo "Unsupported platform: install git, curl, zsh, emacs (28+), hunspell + en_US dict, pandoc manually."
fi

if command -v emacs >/dev/null; then
  EMACS_MAJOR="$(emacs --version | head -1 | grep -Eo '[0-9]+' | head -1)"
  if [ "${EMACS_MAJOR:-0}" -lt 28 ]; then
    echo "WARNING: Emacs $EMACS_MAJOR found; Spacemacs needs 28+. Install a newer one (e.g. the emacs-snapshot PPA or build from source)."
  fi
fi

echo "== Hunspell dictionary =="
if [ -n "$DICT_DIR" ]; then
  mkdir -p "$DICT_DIR"
  for f in en_US.aff en_US.dic; do
    [ -s "$DICT_DIR/$f" ] || curl -fsSL -o "$DICT_DIR/$f" \
      "https://cgit.freedesktop.org/libreoffice/dictionaries/plain/en/$f"
  done
  echo "ok       $DICT_DIR"
else
  echo "ok       provided by the hunspell-en-us package"
fi

echo "== Spacemacs =="
if [ ! -d "$HOME/.emacs.d" ]; then
  git clone https://github.com/syl20bnr/spacemacs "$HOME/.emacs.d"
else
  echo "ok       ~/.emacs.d exists"
fi

echo "== oh-my-zsh =="
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
  echo "ok       ~/.oh-my-zsh exists"
fi

echo "== zplug / nvm (Linux only; macOS gets them from the Brewfile) =="
if [ "$OS" = "Linux" ]; then
  [ -d "$HOME/.zplug" ] || git clone https://github.com/zplug/zplug "$HOME/.zplug"
  [ -d "$HOME/.nvm" ] || git clone https://github.com/nvm-sh/nvm "$HOME/.nvm"
fi

echo "== Machine-specific git config =="
if [ ! -e "$HOME/.gitconfig.local" ]; then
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
else
  echo "ok       ~/.gitconfig.local exists (left untouched)"
fi

echo "== Linking dotfiles =="
link "$REPO/spacemacs/.spacemacs"           "$HOME/.spacemacs"
link "$REPO/markdown-preview/header.html"   "$HOME/.config/markdown-preview/header.html"
link "$REPO/git/.gitconfig"                 "$HOME/.gitconfig"
link "$REPO/zsh/.zshrc"                     "$HOME/.zshrc"

echo "== authinfo =="
if [ ! -e "$HOME/.authinfo" ]; then
  cp "$REPO/authinfo/.authinfo.example" "$HOME/.authinfo"
  chmod 600 "$HOME/.authinfo"
  echo "created  ~/.authinfo from template -- edit it and set your real API key"
else
  echo "ok       ~/.authinfo exists (left untouched)"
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
