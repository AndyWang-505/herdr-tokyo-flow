#!/usr/bin/env bash
# Claude Code hook for the Tokyo Night Glass layout. Outside Herdr it does nothing.
#   record  remembers which conversation runs in this terminal, so tokyo-queue can reopen it
#           with `claude --resume` after Herdr restores the terminal (reboot, core crash)
#   stop    the same, and notes the first line of Claude's reply for the notification
#   ask     notes what Claude is asking you
#   failed  notes the API error the turn stopped on
#   end     forgets the conversation when you ended it yourself
# Hook JSON arrives on stdin.
[ -n "$HC_TERMINAL_ID" ] || exit 0
herdr=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
input=$(cat)
IFS=$'\x1f' read -r session cwd agent reason < <(
  jq -r '[.session_id, .cwd, .agent_id, .reason] | map(. // "") | join("\u001f")' <<<"$input" 2>/dev/null
) || exit 0
# Subagents share the terminal with their main conversation.
[ -z "$agent" ] || exit 0

resume="$herdr/data/tokyo-resume/$HC_TERMINAL_ID.json"

record() {
  [ -n "$session" ] && [ -n "$cwd" ] || return
  # `claude --resume` finds a conversation from the folder Claude started in, not the one it has cd'ed to.
  IFS=$'\t' read -r pid started < <("$HOME/.local/bin/hc" get "$HC_TERMINAL_ID" 2>/dev/null | jq -r '[.pid // "", .foreground.cwd // ""] | @tsv')
  [ -n "$pid" ] || return
  [ -z "$started" ] || cwd=$started
  mkdir -p "${resume%/*}"
  jq -n --arg s "$session" --arg c "$cwd" --argjson p "$pid" '{program: "claude", session: $s, cwd: $c, pid: $p}' >"$resume.tmp" && mv "$resume.tmp" "$resume"
}

# What the notification says: the first non-blank line of the given field.
note() {
  local file="$herdr/data/tokyo-notes/$HC_TERMINAL_ID.json" text
  text=$(jq -r "$2 // empty" <<<"$input" 2>/dev/null | sed -n '/[^[:space:]]/{s/^[[:space:]]*//;p;q;}')
  mkdir -p "${file%/*}"
  jq -n --arg k "$1" --arg t "$text" --argjson at "$(($(date +%s) * 1000))" '{kind: $k, text: $t, at: $at}' >"$file.tmp" && mv "$file.tmp" "$file"
}

case $1 in
record) record ;;
stop)
  record
  note done .last_assistant_message
  ;;
ask) note ask .message ;;
failed) note failed '(.error // .last_assistant_message)' ;;
end)
  # Only a conversation the person ended is forgotten; one stopped by a shutdown comes back.
  case $reason in
  prompt_input_exit | clear | logout) rm -f "$resume" ;;
  esac
  ;;
esac
exit 0
