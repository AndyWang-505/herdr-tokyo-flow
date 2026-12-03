#!/usr/bin/env bash
# Branch review for the Tokyo Night Glass layout (cmd-r). Opens Neovim with diffview on what
# the branch changed since it forked from its base; 1 / 2 / 3 there switch between the branch
# diff, the uncommitted changes and the branch's commits. When other worktrees of the repo
# have changes, an fzf list asks which one to review, and quitting Neovim returns to it.
#
# The base is the open PR's base branch when it is fetched; otherwise whichever of the newest
# release/* and the default branch HEAD forked from most recently. Remote branches come from
# upstream in a fork and origin otherwise.
#
# Neovim runs with its own config (NVIM_APPNAME=tokyo-review, set up by install.sh), so the
# person's own Neovim setup is never touched.

nvim_app=${TOKYO_REVIEW_NVIM:-tokyo-review}

die() {
  echo "$*"
  read -rsn1 -p 'Press any key to close'
  exit 1
}

review() {
  NVIM_APPNAME=$nvim_app exec nvim --cmd 'let g:review_popup = 1' "$@"
}

tilde() {
  case $1 in
  "$HOME" | "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;;
  *) printf '%s' "$1" ;;
  esac
}

# Uncommitted changes, or commits not yet in any release/* or default branch.
# With no remote branches to compare against, only uncommitted changes count.
has_changes() {
  [ -n "$(git -C "$1" status --porcelain 2>/dev/null | head -1)" ] && return 0
  local bases
  bases=$(git -C "$1" for-each-ref --format='%(refname)' refs/remotes/origin/release/ refs/remotes/upstream/release/
    git -C "$1" symbolic-ref -q refs/remotes/origin/HEAD
    git -C "$1" symbolic-ref -q refs/remotes/upstream/HEAD)
  [ -n "$bases" ] || return 1
  # shellcheck disable=SC2086
  [ -n "$(git -C "$1" rev-list -1 --no-merges HEAD --not $bases 2>/dev/null)" ]
}

# This repo, plus its other worktrees that have changes; this repo is skipped when it has
# nothing to show and others do.
candidates() {
  local current others dir
  current=$(git rev-parse --show-toplevel 2>/dev/null) || current=$PWD
  others=$(git -C "$current" worktree list --porcelain 2>/dev/null |
    awk '/^worktree /{ dir = substr($0, 10) } /^bare$/{ dir = "" } /^$/{ if (dir != "") print dir; dir = "" }' |
    awk -v current="$current" 'NF && $0 != current && !seen[$0]++' | while IFS= read -r dir; do
    [ -d "$dir" ] && has_changes "$dir" && printf '%s\n' "$dir"
  done)
  if [ -z "$others" ]; then
    printf '%s\n' "$current"
  elif has_changes "$current"; then
    printf '%s\n%s\n' "$current" "$others"
  else
    printf '%s\n' "$others"
  fi
}

choose() {
  local key=$'\e[1;38;2;130;170;255m' does=$'\e[22;38;2;115;122;162m' sep=$'\e[38;2;59;66;97m'
  while IFS= read -r dir; do printf '%s\t%s\n' "$dir" "$(tilde "$dir")"; done |
    fzf --reverse --delimiter '\t' --with-nth 2 --bind "load:pos($1)" \
      --style full:sharp --info hidden --highlight-line --prompt '❯ ' --pointer '▌' --gutter ' ' \
      --color 'fg:#c8d3f5,fg+:#82aaff,bg+:-1,hl:#82aaff,hl+:#82aaff,prompt:#82aaff,pointer:#82aaff' \
      --color 'border:#82aaff,gap-line:#3b4261,label:#82aaff,query:#c8d3f5,gutter:-1' \
      --input-label ' Review ' --list-label-pos bottom \
      --list-label " ${key}enter ${does}review, quitting nvim comes back here  ${sep}·  ${key}esc ${does}close " |
    cut -f1
}

# Prints "<fork point> <base>"
find_fork() {
  local remote=origin base candidate fork ahead best_fork best_ahead
  git remote get-url upstream >/dev/null 2>&1 && remote=upstream

  base=$(gh pr view --json state,baseRefName -q 'select(.state == "OPEN") | .baseRefName' 2>/dev/null)
  if [ -n "$base" ] && fork=$(git merge-base HEAD "$remote/$base" 2>/dev/null); then
    printf '%s %s\n' "$fork" "$remote/$base"
    return
  fi

  for candidate in \
    "$(git for-each-ref --sort=-v:refname --count=1 --format='%(refname:short)' "refs/remotes/$remote/release/*")" \
    "$(git symbolic-ref -q --short "refs/remotes/$remote/HEAD")"; do
    [ -n "$candidate" ] && fork=$(git merge-base HEAD "$candidate" 2>/dev/null) || continue
    ahead=$(git rev-list --count "$fork..HEAD")
    if [ -z "$best_ahead" ] || [ "$ahead" -lt "$best_ahead" ]; then
      base=$candidate best_fork=$fork best_ahead=$ahead
    fi
  done
  [ -n "$best_fork" ] || return 1
  printf '%s %s\n' "$best_fork" "$base"
}

# Without a base, Neovim gets no fork point and shows only the uncommitted changes.
open_review() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "Not a git repository: $PWD"
  command -v nvim >/dev/null || die "Review needs Neovim (nvim)"

  echo 'Finding the base branch...'
  local fork base quote="'"
  read -r fork base <<<"$(find_fork)"
  [ -n "$fork" ] || review -c 'ReviewMode uncommitted'
  # Doubling ' keeps a branch name like it's inside the vimscript string
  review --cmd "let g:review_fork = '$fork' | let g:review_base = '${base//$quote/$quote$quote}'" -c 'ReviewMode branch'
}

dirs=$(candidates)

if [ "$(wc -l <<<"$dirs")" -eq 1 ]; then
  cd "$dirs" || die "Cannot open $dirs"
  open_review
fi

command -v fzf >/dev/null || die "Several worktrees have changes; choosing one needs fzf"
# Each review runs in a subshell, so quitting Neovim returns to the list, on the one just reviewed
position=1
while dir=$(choose "$position" <<<"$dirs") && [ -n "$dir" ]; do
  position=$(grep -nxF "$dir" <<<"$dirs" | cut -d: -f1)
  (cd "$dir" && open_review)
done
