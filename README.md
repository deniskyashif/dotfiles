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

## Not in this repo

- Real secrets. `authinfo/.authinfo.example` is a template with a placeholder key; `install.sh` copies it to
  `~/.authinfo` (mode 600) if that file doesn't exist. Edit it to set the actual gptel/Azure Foundry key.
  Never commit `~/.authinfo` itself.

## Markdown preview

`SPC m c P` in a markdown buffer renders via pandoc with GitHub CSS and mermaid diagrams
(`markdown-preview/header.html`). The CSS and mermaid load from a CDN, so you need to be online.
