#!/bin/sh

# Source this file and call source_worktree_fingerprint with a repository path.
# Successful calls print only a SHA-256 digest; temporary records hold metadata and file digests.
source_worktree_fingerprint() (
  set -eu

  if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
    printf '%s\n' 'source-worktree-fingerprint: repository directory is required' >&2
    exit 2
  fi
  root=$1
  if ! root=$(git -C "$root" rev-parse --show-toplevel 2>/dev/null); then
    printf '%s\n' 'source-worktree-fingerprint: Git repository could not be resolved' >&2
    exit 1
  fi

  if command -v shasum >/dev/null 2>&1; then
    hasher=shasum
  elif command -v sha256sum >/dev/null 2>&1; then
    hasher=sha256sum
  else
    printf '%s\n' 'source-worktree-fingerprint: no SHA-256 utility is available' >&2
    exit 1
  fi

  scratch=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-source-fingerprint.XXXXXXXX") || {
    printf '%s\n' 'source-worktree-fingerprint: temporary workspace could not be created' >&2
    exit 1
  }
  trap 'rm -rf -- "$scratch"' 0
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  paths=$scratch/paths
  records=$scratch/records
  staged_deletions=$scratch/staged-deletions
  unmerged=$scratch/unmerged

  if ! git -C "$root" diff --cached --name-only --diff-filter=D -z HEAD -- \
      CMakeLists.txt cmake/ src/ include/ scripts/ tests/ > "$staged_deletions"; then
    printf '%s\n' 'source-worktree-fingerprint: staged-input deletion check failed' >&2
    exit 1
  fi
  if [ -s "$staged_deletions" ]; then
    printf '%s\n' 'source-worktree-fingerprint: staged input deletion detected' >&2
    exit 1
  fi
  if ! git -C "$root" ls-files -u -z -- CMakeLists.txt cmake/ src/ include/ scripts/ tests/ \
      > "$unmerged"; then
    printf '%s\n' 'source-worktree-fingerprint: unmerged-input check failed' >&2
    exit 1
  fi
  if [ -s "$unmerged" ]; then
    printf '%s\n' 'source-worktree-fingerprint: unmerged input detected' >&2
    exit 1
  fi
  # Imports can create ignored bytecode beside the Python verification tools.
  # Keep hashing tracked files and other untracked inputs without hashing caches.
  if ! git -C "$root" ls-files -z --cached --others --exclude='__pycache__/' -- \
      CMakeLists.txt cmake/ src/ include/ scripts/ tests/ > "$paths"; then
    printf '%s\n' 'source-worktree-fingerprint: input enumeration failed' >&2
    exit 1
  fi
  if [ ! -s "$paths" ]; then
    printf '%s\n' 'source-worktree-fingerprint: no declared build inputs were enumerated' >&2
    exit 1
  fi

  if ! xargs -0 -n 1 sh -c '
    set -eu
    root=$0
    hasher=$1
    path=$2
    case "$path" in
      CMakeLists.txt|cmake/*|src/*|include/*|scripts/*|tests/*) ;;
      *) printf "%s\n" "source-worktree-fingerprint: Git returned an out-of-scope path" >&2; exit 1 ;;
    esac
    file=$root/$path
    if [ ! -f "$file" ] || [ ! -r "$file" ]; then
      printf "%s\n" "source-worktree-fingerprint: declared input is missing, unreadable, or not a regular file" >&2
      exit 1
    fi
    if [ -L "$file" ]; then
      link_target=$(readlink "$file") || {
        printf "%s\n" "source-worktree-fingerprint: input link could not be read" >&2
        exit 1
      }
      file_type=symlink
    else
      link_target=
      file_type=file
    fi
    if [ -x "$file" ]; then file_mode=executable; else file_mode=non-executable; fi
    if [ "$hasher" = shasum ]; then
      hash_line=$(shasum -a 256 "$file") || {
        printf "%s\n" "source-worktree-fingerprint: input hashing failed" >&2
        exit 1
      }
    else
      hash_line=$(sha256sum "$file") || {
        printf "%s\n" "source-worktree-fingerprint: input hashing failed" >&2
        exit 1
      }
    fi
    content_digest=${hash_line%% *}
    if [ "${#content_digest}" -ne 64 ]; then
      printf "%s\n" "source-worktree-fingerprint: input hash output was incomplete" >&2
      exit 1
    fi
    case "$content_digest" in
      *[!0123456789abcdef]*)
        printf "%s\n" "source-worktree-fingerprint: input hash output was invalid" >&2
        exit 1
        ;;
    esac
    printf "%s\000%s\000%s\000%s\000%s\000" \
      "$path" "$file_type" "$link_target" "$file_mode" "$content_digest"
  ' "$root" "$hasher" < "$paths" > "$records"; then
    printf '%s\n' 'source-worktree-fingerprint: input hashing or enumeration was incomplete' >&2
    exit 1
  fi

  if [ "$hasher" = shasum ]; then
    final_hash_line=$(shasum -a 256 "$records") || {
      printf '%s\n' 'source-worktree-fingerprint: aggregate hashing failed' >&2
      exit 1
    }
  else
    final_hash_line=$(sha256sum "$records") || {
      printf '%s\n' 'source-worktree-fingerprint: aggregate hashing failed' >&2
      exit 1
    }
  fi
  final_digest=${final_hash_line%% *}
  if [ "${#final_digest}" -ne 64 ]; then
    printf '%s\n' 'source-worktree-fingerprint: aggregate hash output was incomplete' >&2
    exit 1
  fi
  case "$final_digest" in
    *[!0123456789abcdef]*)
      printf '%s\n' 'source-worktree-fingerprint: aggregate hash output was invalid' >&2
      exit 1
      ;;
  esac
  printf '%s\n' "$final_digest"
)
