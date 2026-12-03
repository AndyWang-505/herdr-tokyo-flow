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
| `cmd-r` | Review the branch (optional, see [Branch review](#branch-review)) |
| `ctrl-1`… | Pinned spaces come first, so these show them |

`cmd-p` replaces Herdr's own picker; the Herdr agent asks before it changes a key you already use.

## Install

Ask the agent in Herdr: “add https://github.com/AndyWang505/herdr-tokyo-flow”. It copies `layouts/` and `mods/`, merges `keys.json` into yours and switches to the layout.

By hand: copy `layouts/tokyo-glass.json`, `layouts/tokyo-glass.jpg`, `layouts/tokyo-glass.svg` and each folder in `mods/` into `~/.config/herdr-app/`, merge `keys.json` into your own, then run `layout.switch tokyo-glass` from the command palette.

Requirements:

- `git` and the GitHub CLI `gh` (signed in) for PR badges and next steps.
- `lazygit` for `cmd-g`. The popup layers the bundled Tokyo Night theme over your own lazygit config.
- `cmd-r` needs the optional [branch review](#branch-review); without it the Review button stays hidden.

## Branch review

`cmd-r` opens what the current branch changed since it forked from its base, in Neovim with [diffview](https://github.com/sindrets/diffview.nvim): `1` the branch diff, `2` the uncommitted changes, `3` the branch's commits. Files open read-only; `<space>ge` allows editing. When other worktrees of the repo have changes, a list asks which one to review, and quitting Neovim returns to it.

It's optional. To install it:

```sh
extras/review/install.sh
```

It needs `git` and Neovim 0.10 or later, and uses `fzf` (the worktree list) and `gh` (the PR's base branch) when they are there. Neovim runs with its own config in `~/.config/tokyo-review` (`NVIM_APPNAME=tokyo-review`), so your own Neovim setup isn't touched. Run the script again to update.

To use another tool instead, set `review_command` in `~/.config/herdr-app/mods/tokyo-repo-popup/mod.json`; it runs in the repo's folder:

```json
"settings": { "review_command": "nvim -c DiffviewOpen" }
```

`git difftool -d`, `tig` or `lazygit log` work too.

## Background

The frosted-glass look comes from a blurred picture behind the window, not from live blur. The layout's root `background` is an image, the cards over it are semi-transparent (`#1a1b26cc`) and the terminals are fully transparent (`terminal_opacity: 0`), so the picture shows through everything.

Why a picture that is already blurred: Herdr's `window_blur` blurs whatever is behind the window at a strength you can't set, and a busy desktop turns into a smear that makes text hard to read. A blurred picture looks the same every time, you pick how soft it is, and the window stays readable.

The layout ships with `layouts/tokyo-glass.jpg`, a generated Tokyo Night gradient. The preview above uses my desktop wallpaper, set up like this:

1. Blur your wallpaper:

   ```sh
   swift tools/blur-wallpaper.swift ~/Pictures/wallpaper.jpg ~/.config/herdr-app/layouts/my-wallpaper.jpg
   ```

   An optional third argument sets the blur radius: the default 20 keeps shapes, 40 leaves only colors. Busy or bright pictures read better with more blur.
2. In `~/.config/herdr-app/layouts/tokyo-glass.json`, point the root background at it. Herdr applies the change when you save.

   ```json
   "background": { "image": "layouts/my-wallpaper.jpg", "fit": "cover" }
   ```

Using the same picture as your desktop wallpaper makes the window look see-through.

## Claude Code hook

One hook script, `tools/claude-hook.sh`, does two things for Claude Code:

- **Notifications that say what happened.** Herdr's toasts for an agent read like `💬 shop-web · PROJ-150 a11y` with Claude's question underneath, or `✅ …` with the first line of its reply, or `⚠️ …` with the API error. Without the hook they still show, with a plain sentence such as “Claude Code finished”.
- **Reopening conversations after a restart**, described below.

Copy `tools/claude-hook.sh` to `~/.config/herdr-app/tools/` and add it to `~/.claude/settings.json`. It needs `jq`; outside Herdr it does nothing.

```json
{
  "hooks": {
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-hook.sh\" record", "timeout": 5 }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-hook.sh\" stop", "timeout": 5 }] }],
    "Notification": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-hook.sh\" ask", "timeout": 5 }] }],
    "StopFailure": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-hook.sh\" failed", "timeout": 5 }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "\"$HOME/.config/herdr-app/tools/claude-hook.sh\" end", "timeout": 5 }] }]
  }
}
```

## Reopen agents after a restart

Herdr brings terminals back in place after a reboot or a core crash, but as a shell. `tokyo-queue` reopens the agent that was running there:

- Claude Code: the exact conversation, with `claude --resume`, once the [Claude Code hook](#claude-code-hook) is set up.
- Codex, Gemini CLI and OpenCode: the latest conversation in that folder, with no setup.

A conversation you end yourself (`/exit`, `ctrl-c`, `/clear`) is not reopened.

## Develop

- `tools/sync.sh` copies the layout and mods from a working Herdr home into this repo and swaps the background for the generated one.
- `npm test` runs the tests for the queue order, next steps and sidebar rules.
- `tools/tokyo-glass-bg.swift` generates the background.

## Credits

See [NOTICE](NOTICE). Licensed under the [Apache License 2.0](LICENSE).
