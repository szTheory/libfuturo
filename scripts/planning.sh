#!/bin/sh
set -eu

root=$(git rev-parse --show-toplevel)
# A parent hook can export an alternate index and worktree. Do not pass them to the submodule.
unset $(git rev-parse --local-env-vars)
cd "$root"
repo=szTheory/libfuturo-planning
url="https://github.com/$repo.git"

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

mounted() {
  [ -e .planning/.git ] && [ ! -L .planning ] &&
    [ "$(git -C .planning rev-parse --show-toplevel)" = "$root/.planning" ]
}

private_remote() {
  [ "$(gh repo view "$repo" --json visibility --jq .visibility)" = PRIVATE ] ||
    die 'Planning sync requires verified access to the private GitHub repository.'
}

checkpoint() {
  git -C .planning add -A
  if ! git -C .planning diff --cached --quiet; then
    git -C .planning commit -m "${1:-docs: checkpoint OpenGSD planning}"
  fi
}

case "${1:-}" in
  setup)
    hooks=$(git config --get core.hooksPath || :)
    case "$hooks" in
      ''|.githooks) ;;
      *) die 'An existing core.hooksPath is configured. Integrate the repository hooks before setup.' ;;
    esac
    private_remote
    git config --local core.hooksPath .githooks
    git submodule init -- .planning
    if ! mounted; then
      git -c 'credential.https://github.com.helper=!gh auth git-credential' submodule update --init -- .planning
    fi
    mounted || die 'The planning submodule did not initialize.'
    [ "$(git -C .planning remote get-url origin)" = "$url" ] || die 'Unexpected planning remote.'
    if ! git -C .planning symbolic-ref --quiet HEAD >/dev/null; then
      git -C .planning switch main
    fi
    git -C .planning config --local core.hooksPath "$root/.githooks/planning"
    ;;
  checkpoint|push|pull)
    mounted || die 'Private planning is not initialized. Run scripts/planning.sh setup.'
    [ "$(git -C .planning symbolic-ref --quiet --short HEAD)" = main ] ||
      die 'Check out main inside the planning submodule before syncing.'
    case "$1" in
      checkpoint) checkpoint "${2:-}" ;;
      push|pull)
        [ "$(git -C .planning remote get-url --push --all origin)" = "$url" ] &&
          [ "$(git -C .planning remote get-url --all origin)" = "$url" ] || die 'Unexpected planning remote.'
        private_remote
        if [ "$1" = push ]; then
          checkpoint
          git -C .planning -c 'credential.https://github.com.helper=!gh auth git-credential' push origin HEAD:refs/heads/main
        else
          git -C .planning -c 'credential.https://github.com.helper=!gh auth git-credential' pull --ff-only origin main
        fi
        ;;
    esac
    ;;
  *) die 'Usage: scripts/planning.sh setup | checkpoint [message] | push | pull' ;;
esac
