#!/usr/bin/env bash
# Idempotent: safe to re-run. Existing files are backed up as <file>.bak.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"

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

echo "== Packages =="
if [ "$OS" = "Darwin" ]; then
  command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }
  brew bundle --file="$REPO/Brewfile"
  DICT_DIR="$HOME/Library/Spelling"
elif command -v apt-get >/dev/null; then
  sudo apt-get update
  sudo apt-get install -y git emacs hunspell hunspell-en-us pandoc zsh curl
  DICT_DIR=""
else
  echo "Unsupported platform: install git, emacs, hunspell (+en_US dict), pandoc, zsh manually."
  DICT_DIR=""
fi

echo "== Hunspell dictionary =="
if [ -n "$DICT_DIR" ]; then
  mkdir -p "$DICT_DIR"
  for f in en_US.aff en_US.dic; do
    [ -s "$DICT_DIR/$f" ] || curl -fsSL -o "$DICT_DIR/$f" \
      "https://cgit.freedesktop.org/libreoffice/dictionaries/plain/en/$f"
  done
  echo "ok       $DICT_DIR"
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

cat <<'EOF'

Done. Manual steps:
  - Put your real gptel/Azure key into ~/.authinfo (the repo only has a template).
  - Start Emacs; Spacemacs installs its packages on first launch.
  - Open a new shell (zplug will offer to install plugins).
EOF
