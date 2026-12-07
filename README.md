# dotfiles

| Path | Linked to |
| --- | --- |
| `spacemacs/.spacemacs` | `~/.spacemacs` |
| `markdown-preview/header.html` | `~/.config/markdown-preview/header.html` |
| `git/.gitconfig` | `~/.gitconfig` |
| `zsh/.zshrc` | `~/.zshrc` |

## Install

```sh
git clone <repo-url> ~/Workspace/dotfiles
cd ~/Workspace/dotfiles
./install.sh
```

The script installs hunspell and pandoc (plus other tools from the `Brewfile` on macOS), downloads the
`en_US` spelling dictionary, clones Spacemacs and oh-my-zsh if missing, and symlinks the files above.
Existing files are backed up as `*.bak`. Re-running is safe.

## Platforms

| Platform | Package source |
| --- | --- |
| macOS | Homebrew (`Brewfile`) |
| Debian/Ubuntu Linux | `apt` (emacs, hunspell, hunspell-en-us, pandoc, zsh, fonts-firacode) |
| WSL (Ubuntu/Debian) | same as Linux, plus `wslu` so `SPC m c P` opens the preview in the Windows browser |

On Linux and WSL, zplug and nvm are cloned into `~/.zplug` and `~/.nvm`. Spacemacs needs Emacs 28+; the
installer warns if the apt version is older. On WSL, GUI Emacs requires WSLg (Windows 11 or recent Windows 10).

Machine-specific git settings (credential helper) live in `~/.gitconfig.local`, which `install.sh` generates
(`osxkeychain` on macOS, Git Credential Manager on WSL, `store` on plain Linux). It's included by `.gitconfig`
and is not tracked.

## Not in this repo

- Real secrets. `authinfo/.authinfo.example` is a template with a placeholder key; `install.sh` copies it to
  `~/.authinfo` (mode 600) if that file doesn't exist. Edit it to set the actual gptel/Azure Foundry key.
  Never commit `~/.authinfo` itself.

## Markdown preview

`SPC m c P` in a markdown buffer renders via pandoc with GitHub CSS and mermaid diagrams
(`markdown-preview/header.html`). The CSS and mermaid load from a CDN, so you need to be online.

## macOS: Emacs Plus

The Brewfile installs `d12frosted/emacs-plus@30` (not the `emacs` cask). To get it in `/Applications`, run
`ln -s "$(brew --prefix emacs-plus@30)/Emacs.app" /Applications` after install.
