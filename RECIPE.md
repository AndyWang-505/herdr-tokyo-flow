# Tokyo Night Glass

Two floating glass cards over a blurred dark wallpaper, in Tokyo Night Moon colors. The left card lists spaces as a tree with their agents beneath and a strip of agent pets at the bottom; the right card holds the tabs, the terminals and a one-line status bar with agent counts and the next step for the current branch.

![Tokyo Night Glass](preview.png)

## What you see

- **Window:** no title bar, traffic lights at (12, 16). The wallpaper `layouts/tokyo-glass.jpg` covers the window; the root row has 6px padding and a 6px gap. Terminals are transparent (`terminal_opacity: 0`) with 14×12px padding.
- **Sidebar card** (left, 280px, 220–480px): background `#1a1b26cc`, 1px border `#82aaff33`, radius 12, large shadow. Top to bottom:
  - Brand row, 46px (`workspace-chrome`), draggable.
  - Spaces tree (`tokyo-sidebar`), fills the rest. Header “Spaces” in 11.5px `#737aa2` with a `+` button. Space rows 30px: an 18px avatar (radius 6, Tokyo Night Moon color, dark letter `#1b1d2b`), the name in 13px `#c8d3f5`, the branch in 11px `#737aa2`, a PR badge (`#2391`, purple when merged, green when open, red when closed or CI failed), and on pinned spaces a `ctrl 1` key box and a pin. Agent and tab rows hang from 1px connector lines under the avatar: program icon 16px, name 13px, elapsed time 11px, status mark. A 1px line separates pinned spaces from the rest.
  - Agent pets, 136px (`tokyo-queue`, `view: "pets"`). Header “Agents” and “N need you” in `#ff757f`. Up to five 64px cells: a status bubble, the agent's program icon at 28px, a shadow bar and the name in 10px. Queued agents carry their cmd-i position (1, 2, 3). Past five agents the last cell shows `+N`.
  - Footer, 69px (`workspace-chrome` footer): Settings, Add machine.
- **Work card** (right): same glass background, border, radius and shadow.
  - Tab bar, 42px: Herdr's `tabs` and, 136px on the right, Git and Review buttons (`tokyo-repo-popup`).
  - Body: 6px padding; terminals framed with 1px `#82aaff33` borders, radius 10, focused `#82aaff80`, 30px pane header. A hidden 340px Files panel can slide in on the right.
  - Status bar, 28px: “This computer”, the branch, colored agent counts (`tokyo-queue`); on the right, 440px, the ticket, an arrow and the next step (`tokyo-next-step`), then “⌘⇧P commands”.
- **Popups:** solid `#1e2030`, radius 12, 1px border, large shadow. Key hints sit in small key boxes (1px border, radius 4, 10px text).

## How it behaves

- **Statuses:** blocked shows a red “Needs you” pill in the tree, a red pulsing `!` bubble and a hopping pet; working shows a spinner and elapsed time and a pet bobbing 2px; done shows a green dot and a green shadow bar; idle shows a hollow dot, `zz` and a faded pet.
- **Tree:** click a space to show it, an agent to focus its pane, a tab to show it. Right-click a space for Herdr's space menu. Hovering a space shows a pin; pinned spaces move to the top in pin order and Herdr's own order follows, so `ctrl-1`… show them. Worktrees nest under the space on their repo's main checkout.
- **`cmd-i`:** opens the next agent in the queue in a popup (88% of the window, title bar with status dot, program icon, name, space, status, `⌘I next`, Go to and close): blocked first, then working for 20 minutes or more, then done, each longest-waiting first. A finished agent is marked seen. With nothing left it closes the popup and says “Nothing needs you” for 2 seconds. Clicking the counts or a pet does the same for that agent.
- **Focus mode (`cmd-shift-f`):** only agents in pinned spaces raise toasts or system notifications. The status bar turns light blue with a “Focus” chip; click it to turn off.
- **Next step:** from the agent's status, the PR (`gh pr list --state all --head <branch>`) and CI: Answer the agent, Agent working, Open a PR, Mark ready for review, Fix CI, Address review, Wait for CI, Merge, Waiting for review, Merged: switch branch, Remove the worktree. Accent when it is yours to do. Click to check again. Main branches show nothing.
- **Popups:** `cmd-g` lazygit and `cmd-r` review open at 88% of the window with a title bar naming repo and branch and the keys that close them. Outside a git folder a chooser lists the repos the spaces work in, with ↑↓, enter and esc.
- **Notifications:** Herdr's toasts for blocked and finished agents read `💬 <space> · <agent>` / `✅` / `⚠️` with what Claude asked or replied (from `tools/claude-hook.sh`); agents stuck 20 minutes get a toast too; the Dock badge counts blocked agents.
- **After a restart:** a terminal Herdr restored as a shell gets its agent back: Claude Code with `claude --resume <session>` (recorded by `tools/claude-hook.sh`), Codex, Gemini CLI and OpenCode with their resume-latest commands.

## Built from

- Root row (`toast: "tokyo-toast"`) → `sidebar` column [`brand` block, `lists` block (`tokyo-sidebar`), `pets` block (`tokyo-queue` `{view: "pets"}`), `sidebar-footer` block] and `work` column → `editor` column [`tab-bar` row (`tabs`, `tokyo-repo-popup` `{role: "buttons"}`), `work-body` row (`main` block with the active tab, hidden `panel` column with a `files` stack), `status` row (`tokyo-queue`, `tokyo-next-step`)].
- Shared state: `tokyo.pinned` (space ids, written by the sidebar), `tokyo.focus` (focus mode, written by the queue), `tokyo.pr` (PR per space, written by next-step), `tokyo.alerts` (toast wording per agent, written by the queue), Herdr's `space.colors`.
- Herdr functions: `spaces`, `agents`, `panes`, `focused`, `shared`/`setShared`, `run` (`space.select`, `space.move`, `space.new`, `tab.select`, `pane.focus`, `agent.focus`, `mod.open`), `openOverlay`, `notify`, `setBadge`, `setAgentOrder`, `exec`, `hc` (`get`, `label`, `run`, `kill`, `ls`, `send`).
- Programs: `git`, `gh`, `lazygit`; for `cmd-r`, the `review_command` setting or the optional review in `extras/review` (`review.sh` with Neovim, diffview and fzf).
- Art: `layouts/tokyo-glass.jpg` (the generated wallpaper, `tools/tokyo-glass-bg.swift`) and `layouts/tokyo-glass.svg`, the 320×200 thumbnail Herdr's settings show for the layout (root `"preview"`).
- Shipped mods used: `workspace-chrome`, `tabs`, `pane`, `files`, `menu`, and icons from `mods/workspace-chrome/`.

## Watch out

- Write a mod's `mod.json` (`"place": "none"`) before its `main.js`: Herdr places a mod it finds without one into the layout.
- A popup at any transparency lets the terminal text behind show through; keep popups solid.
- Reloading a mod closes the overlays it opened.
- Five pet cells fit the 220px minimum sidebar; more fold into `+N`.
- `cmd-r` looks for `review_command` in the mod's settings, then `tools/review/review.sh` in Herdr's home, then `~/.config/tmux/scripts/review.sh`; with none the Review button is hidden.
- PR badges for spaces you aren't looking at refresh every 10 minutes, the shown space every 3.

## Done when

- The spaces tree lists every space with agents beneath, and pinning one moves it to the top with `ctrl 1` and a line below it.
- A blocked agent shows “Needs you” in the tree, a hopping pet numbered 1, and `cmd-i` peeks it.
- The status bar names the next step of a branch with an open PR, and `Merged: switch branch` once it is merged.
- `cmd-g` opens lazygit in Tokyo Night colors and `q` closes the popup.
- With focus mode on, an agent in an unpinned space raises no toast; one in a pinned space does.
- `npm test` passes.
