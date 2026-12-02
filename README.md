# Tokyo Night Glass

A frosted-glass [Herdr](https://herdr.dev) layout in Tokyo Night Moon colors, built for running several coding agents at once: a spaces tree on the left, a strip of agent pets that shows who needs you, and a status bar that tells you the next step for the branch you are on.

![Tokyo Night Glass](preview.png)

## What's inside

| Mod | What it does |
|---|---|
| `tokyo-sidebar` | Spaces as a tree: each space with its agents and tabs beneath, worktrees under their repo, PR badges, pinned spaces on top with `ctrl 1`… |
| `tokyo-queue` | Agent pets in the sidebar, agent counts in the status bar, `cmd-i` to jump to the next agent that needs you, focus mode, background notifications, Dock badge, reopening agents after a restart |
| `tokyo-next-step` | The next step for the current branch, worked out from the agent, the PR and CI: answer the agent, open a PR, fix CI, address review, merge… |
| `tokyo-repo-popup` | `cmd-g` opens lazygit and `cmd-r` opens a branch review, each in a popup over the window |
| `tokyo-picker` | `cmd-p` to go to any tab, space or agent |
| `tokyo-toast` | Notifications in the same glass style, with focus mode applied |

## Keys

| Key | Action |
|---|---|
| `cmd-p` | Go to a tab, space or agent |
| `cmd-i` | Next agent that needs you (closes when nothing is left) |
| `cmd-shift-f` | Focus mode: only pinned spaces notify |
| `cmd-g` | lazygit for the focused repo |
| `cmd-r` | Review the branch (needs `review.sh`, see below) |
| `ctrl-1`… | Pinned spaces come first, so these show them |

## Install

Ask the agent in Herdr: “add https://github.com/AndyWang505/herdr-tokyo-flow”. It copies `layouts/` and `mods/`, merges `keys.json` into yours and switches to the layout.

By hand: copy `layouts/tokyo-glass.json`, `layouts/tokyo-glass.jpg` and each folder in `mods/` into `~/.config/herdr-app/`, merge `keys.json` into your own, then run `layout.switch tokyo-glass` from the command palette.

Requirements:

- `git` and the GitHub CLI `gh` (signed in) for PR badges and next steps.
- `lazygit` for `cmd-g`. The popup layers the bundled Tokyo Night theme over your own lazygit config.
- `cmd-r` runs `~/.config/tmux/scripts/review.sh` from [my dotfiles](https://github.com/AndyWang505/dotfiles) (Neovim with diffview). Without it the Review button stays hidden.

## Reopen agents after a restart

Herdr brings terminals back in place after a reboot or a core crash, but as a shell. `tokyo-queue` reopens the agent that was running there:

- Claude Code: the exact conversation, with `claude --resume`. Add this hook to `~/.claude/settings.json` so each conversation is recorded:

  ```json
  {
    "hooks": {
      "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-resume-hook.sh\" record", "timeout": 5 }] }],
      "Stop": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-resume-hook.sh\" record", "timeout": 5 }] }],
      "SessionEnd": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-resume-hook.sh\" end", "timeout": 5 }] }]
    }
  }
  ```

  and copy `tools/claude-resume-hook.sh` to `~/.config/herdr-app/tools/`. It needs `jq`. Outside Herdr the hook does nothing.
- Codex, Gemini CLI and OpenCode: the latest conversation in that folder, with no setup.

A conversation you end yourself (`/exit`, `ctrl-c`, `/clear`) is not reopened.

## Develop

- `tools/sync.sh` copies the layout and mods from a working Herdr home into this repo and swaps the background for the generated one.
- `npm test` runs the tests for the queue order, next steps and sidebar rules.
- `tools/tokyo-glass-bg.swift` generates the background.

## Credits

See [NOTICE](NOTICE). Licensed under the [Apache License 2.0](LICENSE).
