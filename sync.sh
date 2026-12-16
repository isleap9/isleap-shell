#!/usr/bin/env bash
# sync.sh — pull, commit and push local isleap-shell changes to GitHub.
#
# Live edits under ~/.config/quickshell and ~/.config/matugen already land in
# this checkout because they are symlinks into it, so this script only syncs
# git with origin.
#
# Usage:
#   ./sync.sh                 pull, commit any changes, and push
#   ./sync.sh "message"       same, with a custom commit message
#   ./sync.sh --pull          fetch and pull only (no commit or push)
#   ./sync.sh --help
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO"

bold=$'\e[1m'; green=$'\e[32m'; yellow=$'\e[33m'; red=$'\e[31m'; reset=$'\e[0m'
step() { echo; echo "${bold}${green}==>${reset}${bold} $*${reset}"; }
note() { echo "    $*"; }
warn() { echo "${yellow}  ! $*${reset}"; }
die()  { echo "${red}error: $*${reset}" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: ./sync.sh [--pull] [commit message]

  (no arguments)     fetch + pull with --rebase --autostash, commit local
                     changes, then push the current branch to origin
  "message"          use a custom commit message instead of the default
  --pull             fetch + pull only
  -h, --help         show this help
EOF
}

PULL_ONLY=0
MESSAGE="Sync isleap-shell changes"
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    --pull|--pull-only) PULL_ONLY=1 ;;
    "") ;;
    -*) die "unknown option: $1 (try --help)" ;;
    *) MESSAGE="$1" ;;
esac
[[ $# -le 1 ]] || die "too many arguments (try --help)"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$REPO is not a git repository"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
[[ $BRANCH != "HEAD" ]] || die "detached HEAD — check out a branch first"
git remote get-url origin >/dev/null 2>&1 || die "no 'origin' remote configured"
command -v git >/dev/null 2>&1 || die "git is not installed"

step "Fetching origin"
git fetch origin --prune

if git show-ref --verify --quiet "refs/remotes/origin/$BRANCH"; then
    step "Pulling origin/$BRANCH"
    git pull --rebase --autostash origin "$BRANCH"
else
    note "origin/$BRANCH does not exist yet — will create it on push"
fi

if (( PULL_ONLY )); then
    step "Done"
    note "pulled only (no commit or push)"
    exit 0
fi

step "Staging local changes"
if [[ -z "$(git status --porcelain)" ]]; then
    note "working tree is clean"
else
    git add -A
    if git diff --cached --quiet; then
        note "no content changes to commit"
    else
        git commit -m "$MESSAGE"
        note "committed: $MESSAGE"
    fi
fi

step "Pushing to origin/$BRANCH"
if git show-ref --verify --quiet "refs/remotes/origin/$BRANCH"; then
    if [[ -n "$(git log --oneline "origin/$BRANCH..HEAD")" ]]; then
        git push origin "$BRANCH"
    else
        note "already up to date on origin/$BRANCH"
    fi
else
    git push -u origin "$BRANCH"
fi

step "Done"
git status -sb | head -1
