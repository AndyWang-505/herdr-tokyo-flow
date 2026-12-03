#!/usr/bin/env bash
# Installs tools/claude-hook.sh for Claude Code: copies it into Herdr's tools folder and adds its
# five hooks to Claude Code's settings.json. The settings file is backed up first, existing hooks
# are kept, and running it again adds nothing twice.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
herdr=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
settings=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json
hook="$herdr/tools/claude-hook.sh"

command -v jq >/dev/null || { echo "Needs jq (brew install jq)"; exit 1; }

mkdir -p "$herdr/tools"
cp "$here/claude-hook.sh" "$hook"
chmod +x "$hook"

mkdir -p "$(dirname "$settings")"
[ -s "$settings" ] || echo '{}' >"$settings"
jq empty "$settings" 2>/dev/null || { echo "$settings isn't valid JSON; fix it and run again"; exit 1; }
backup="$settings.bak-$(date +%Y%m%d-%H%M%S)"
cp "$settings" "$backup"

# The command as Claude Code runs it; under the home folder $HOME stays literal.
case $hook in
"$HOME"/*) command="\"\$HOME/${hook#"$HOME"/}\"" ;;
*) command="\"$hook\"" ;;
esac
jq --arg cmd "$command" '
  def add($event; $action):
    ($cmd + " " + $action) as $c
    | if any(.hooks[$event][]?.hooks[]?; .command == $c) then .
      else .hooks[$event] += [{ hooks: [{ type: "command", command: $c, timeout: 5 }] }] end;
  .hooks //= {}
  | add("UserPromptSubmit"; "record") | add("Stop"; "stop") | add("Notification"; "ask")
  | add("StopFailure"; "failed") | add("SessionEnd"; "end")
' "$backup" >"$settings.tmp" && mv "$settings.tmp" "$settings"

echo "Installed $hook"
echo "Hooks added to $settings (backup: $backup)"
