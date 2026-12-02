#!/usr/bin/env bash
# Claude Code hook: remembers which conversation runs in each Herdr terminal, so
# tokyo-queue (mods/tokyo-queue/resume.js) can reopen it with `claude --resume` after the terminal is restored
# (reboot, core crash). Usage: claude-resume-hook.sh record|end, hook JSON on stdin.
# Outside Herdr it does nothing.
[ -n "$HC_TERMINAL_ID" ] || exit 0
dir="$HOME/.config/herdr-app/data/tokyo-resume"
file="$dir/$HC_TERMINAL_ID.json"
input=$(cat)
IFS=$'\x1f' read -r session cwd agent reason < <(
  jq -r '[.session_id, .cwd, .agent_id, .reason] | map(. // "") | join("\u001f")' <<<"$input" 2>/dev/null
) || exit 0
# Subagents share the terminal with their main conversation.
[ -z "$agent" ] || exit 0

case $1 in
record)
  [ -n "$session" ] && [ -n "$cwd" ] || exit 0
  # `claude --resume` finds a conversation from the folder Claude started in, not the one it has cd'ed to.
  IFS=$'\t' read -r pid started < <("$HOME/.local/bin/hc" get "$HC_TERMINAL_ID" 2>/dev/null | jq -r '[.pid // "", .foreground.cwd // ""] | @tsv')
  [ -n "$pid" ] || exit 0
  [ -z "$started" ] || cwd=$started
  mkdir -p "$dir"
  jq -n --arg s "$session" --arg c "$cwd" --argjson p "$pid" '{program: "claude", session: $s, cwd: $c, pid: $p}' >"$file.tmp" && mv "$file.tmp" "$file"
  ;;
end)
  # Only a conversation the person ended is forgotten; one stopped by a shutdown comes back.
  case $reason in
  prompt_input_exit | clear | logout) rm -f "$file" ;;
  esac
  ;;
esac
exit 0
