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

- `~/.authinfo`: the gptel/Azure Foundry key. Create it by hand on each machine.

## Markdown preview

`SPC m c P` in a markdown buffer renders via pandoc with GitHub CSS and mermaid diagrams
(`markdown-preview/header.html`). The CSS and mermaid load from a CDN, so you need to be online.
