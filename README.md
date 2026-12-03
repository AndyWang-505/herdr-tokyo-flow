# Tokyo Night Glass

A frosted-glass [Herdr](https://herdr.dev) layout in Tokyo Night colors, made for running several coding agents at once. See at a glance which agent needs you, jump to it with one key, and know what's next for every branch.

![Tokyo Night Glass](preview.png)

**Needs:** macOS, Herdr 0.1.18 or later, and the GitHub CLI `gh` (signed in) for PR badges and next steps.

## What you get

- **Every space as a tree.** Each space with its agents and tabs beneath, git worktrees under their repo, the branch and its PR (`#142`, green when open, purple when merged, red when CI fails).
- **Agent pets.** A strip at the bottom of the sidebar with one pet per agent: a red `!` hops when it needs you, a green check when it's done, a spinner and minutes while it works. The ones waiting for you are numbered in the order `cmd-i` visits them.
- **`cmd-i` jumps to the next agent that needs you,** most urgent first; press again for the next one. `cmd-shift-i` takes you back to where you started.
- **The next step for your branch,** in the status bar: answer the agent, open a PR, fix CI, address review, merge…
- **Pinned spaces** stay on top and get `ctrl-1`, `ctrl-2`… **Focus mode** lets only pinned spaces notify you.
- **Notifications that say what happened,** like `💬 shop-web · PROJ-150` with Claude's question underneath.
- **Agents come back after a restart:** Claude Code, Codex, Gemini CLI and OpenCode reopen their conversation after a reboot.
- **`cmd-p`** to go to any tab, space or agent.

## Install

**Ask an agent.** In any agent running in Herdr (Claude Code, Codex…), say:

```
add https://github.com/AndyWang505/herdr-tokyo-flow
```

It copies the layout and its mods, adds the keys (asking before it replaces one you use) and switches to it.

**Or by hand:**

```sh
git clone https://github.com/AndyWang505/herdr-tokyo-flow
cd herdr-tokyo-flow
cp layouts/tokyo-glass.* ~/.config/herdr-app/layouts/
cp -R mods/tokyo-* ~/.config/herdr-app/mods/
```

Add these to the `"global"` section of `~/.config/herdr-app/keys.json`:

```json
"cmd-p": "mod.open:tokyo-picker",
"cmd-i": "tokyo-queue.next",
"cmd-shift-i": "tokyo-queue.back",
"cmd-shift-f": "tokyo-queue.focus"
```

`cmd-p` replaces Herdr's own picker. Then open **Settings → Look** and click the Tokyo Night Glass picture.

**To switch back,** pick another layout in Settings → Look. To remove it, delete `~/.config/herdr-app/layouts/tokyo-glass.*` and the `tokyo-*` folders in `~/.config/herdr-app/mods/`.

## Use it

| Key or action | What it does |
|---|---|
| `cmd-i` | Go to the next agent that needs you; press again for the next |
| `cmd-shift-i` | Back to where you were before the first `cmd-i` |
| `cmd-p` | Go to a tab, space or agent |
| Hover a space, click the pin | Pin it to the top; click again to unpin |
| `ctrl-1`, `ctrl-2`… | Show the first, second… space; pinned ones come first |
| `cmd-shift-f` | Focus mode: only pinned spaces notify. Click “Focus” in the status bar to turn it off |
| Click a pet or an agent row | Switch to that agent |
| Click the next step | Check the PR and CI again |

## Optional extras

### Git and review popups

`cmd-g` opens lazygit and `cmd-r` a review of the whole branch, each in a popup, from the separate mod [herdr-tokyo-git](https://github.com/AndyWang505/herdr-tokyo-git). Installed, its Git and Review buttons sit at the right end of the tab bar.

### Claude Code hook

For notifications that quote Claude, and for reopening Claude's exact conversation after a restart:

```sh
tools/install-claude-hook.sh
```

It copies `tools/claude-hook.sh` into `~/.config/herdr-app/tools/` and adds five hooks to `~/.claude/settings.json`, after backing it up; running it again adds nothing twice. It needs `jq`. Outside Herdr the hook does nothing. Without it, notifications use plain sentences (“Claude Code finished”), and Codex, Gemini CLI and OpenCode reopen without any setup.

### Your own wallpaper

The glass look comes from a blurred picture behind the window. The layout ships with a generated Tokyo Night gradient; the preview above uses my desktop wallpaper. To use yours:

```sh
swift tools/blur-wallpaper.swift ~/Pictures/wallpaper.jpg ~/.config/herdr-app/layouts/my-wallpaper.jpg
```

then set the root `background` in `~/.config/herdr-app/layouts/tokyo-glass.json`; Herdr applies it when you save:

```json
"background": { "image": "layouts/my-wallpaper.jpg", "fit": "cover" }
```

A third argument to the script sets the blur: the default 20 keeps shapes, 40 leaves only colors. Using your desktop's own picture makes the window look see-through.

<details><summary>How it's built</summary>

| Mod | Role |
|---|---|
| `tokyo-sidebar` | The spaces tree, pins, worktree nesting, PR badges |
| `tokyo-queue` | Pets, status bar counts, `cmd-i`, focus mode, toast wording, Dock badge, reopening agents |
| `tokyo-next-step` | The next step and PR state per branch (`gh`) |
| `tokyo-picker` | `cmd-p` |
| `tokyo-toast` | Notifications in the glass style |

The mods share state through Herdr's shared store: `tokyo.pinned`, `tokyo.focus`, `tokyo.pr` and `tokyo.alerts`. The cards are semi-transparent and the terminals fully transparent over a pre-blurred picture, rather than Herdr's live `window_blur`, whose strength can't be set. [RECIPE.md](RECIPE.md) describes the whole build.

- `tools/sync.sh` copies the layout and mods from a working Herdr home into this repo.
- `npm test` runs the tests for the queue order, next steps and sidebar rules.
- `tools/tokyo-glass-bg.swift` generates the shipped background.
</details>

## Credits

See [NOTICE](NOTICE). Licensed under the [Apache License 2.0](LICENSE).
