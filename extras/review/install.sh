#!/usr/bin/env bash
# Installs the optional branch review for cmd-r: review.sh into Herdr's tools folder and a
# separate Neovim config (NVIM_APPNAME=tokyo-review) with its plugins. The person's own
# Neovim config is not touched. Run it again to update.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
herdr=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
config=${XDG_CONFIG_HOME:-$HOME/.config}/tokyo-review

need() { command -v "$1" >/dev/null || { echo "Needs $1: $2"; exit 1; }; }
need git "https://git-scm.com"
need nvim "Neovim 0.10 or later, https://neovim.io"
nvim --headless -c 'if !has("nvim-0.10") | cquit | endif' -c 'qa' 2>/dev/null || { echo "Needs Neovim 0.10 or later"; exit 1; }
command -v fzf >/dev/null || echo "Note: without fzf, review opens the current repo only, never a list of worktrees"
command -v gh >/dev/null || echo "Note: without gh, the base branch is found from release/* and the default branch, not the PR"

# A folder of the same name that this script didn't create is left alone.
if [ -e "$config" ] && [ ! -e "$config/.tokyo-review" ]; then
  echo "$config exists and wasn't made by this installer; move it away and run again"
  exit 1
fi

mkdir -p "$herdr/tools/review" "$config"
cp "$here/review.sh" "$herdr/tools/review/review.sh"
chmod +x "$herdr/tools/review/review.sh"
rm -rf "$config/lua" && cp -R "$here/nvim/." "$config/"
touch "$config/.tokyo-review"

echo "Installing the review plugins..."
NVIM_APPNAME=tokyo-review nvim --headless "+Lazy! sync" +qa >/dev/null 2>&1
echo "Done. cmd-r in Herdr now opens the review (reopen the window if the Review button is missing)."
