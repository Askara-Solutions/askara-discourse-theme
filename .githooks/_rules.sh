# The one reader of the branch and commit rules (ASK-813, ASK-1402). POSIX sh and awk only: a git hook runs in repos
# that have no Python or no node, so nothing here may assume either.
#
# Sourced by the git hooks next to it (pre-commit, pre-merge-commit, commit-msg, pre-push) and by the Claude hooks'
# hooks/_commit_rules.sh, which adds the `print` command the skills show. Each repo commits a copy of this folder as
# .githooks/, stamped with VERSION; edit the source in askara-workflow, never a copy.
#
# Config: `.claude/askara-workflow.local.md`. `commit_types` there replaces the default list; `protected_branches`
# replaces the default globs, and an empty list (`[]`) counts as unset, as in loop_harness config_list; a trailing
# ` # comment` on a key line is not part of its value.

DEFAULT_COMMIT_TYPES="feat|fix|docs|ci|refactor|test|chore|style|perf|revert"
# The branching model's protected branches, when the config names none (loop_harness/hooks.py has the same default).
DEFAULT_PROTECTED_BRANCHES="main
staging
cycle/*
hotfix/*"

# resolve_commit_rules <config file> sets ISSUE_PREFIX (an uppercase prefix, or the pattern [A-Z]+ when none is
# configured), ISSUE_PREFIX_SET (1 when the config names a prefix, even [A-Z]+ itself; empty when it falls back) and
# COMMIT_TYPES_RAW (types joined with |, from the config's commit_types or the default).
resolve_commit_rules() {
  ISSUE_PREFIX=""
  ISSUE_PREFIX_SET=""
  COMMIT_TYPES_RAW=""
  if [ -f "$1" ]; then
    # A value that is only a comment (`issue_prefix: # none`) is empty once the key is stripped: drop a leading `#` too.
    ISSUE_PREFIX=$(grep "^issue_prefix:" "$1" | sed 's/issue_prefix:[[:space:]]*//' | sed -e 's/^#.*$//' -e 's/[[:space:]]#.*$//' | tr -d '"' | tr -d "'" | tr '[:lower:]' '[:upper:]' | tr -d '[:space:]')
    # Every form config_list reads (inline, block list, one value), and a bare `feat, fix` split on its commas.
    COMMIT_TYPES_RAW=$(config_list "$1" commit_types | tr ',' '\n' | tr -d ' \t' | awk 'NF' | tr '\n' '|' | sed 's/|$//')
  fi
  if [ -n "$ISSUE_PREFIX" ]; then ISSUE_PREFIX_SET=1; else ISSUE_PREFIX="[A-Z]+"; fi
  [ -n "$COMMIT_TYPES_RAW" ] || COMMIT_TYPES_RAW="$DEFAULT_COMMIT_TYPES"
}

# config_list <config file> <key> prints the key's values, one per line, from an inline list ([a, "b"]), a block list
# (`- a` lines) or one value, with quotes and a trailing ` # comment` dropped; nothing when the key or file is missing.
config_list() {
  [ -f "$1" ] || return 0
  awk -v key="$2" -v q="'" '
    function emit(item) {
      sub(/[[:space:]]+#.*$/, "", item)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", item)
      gsub(/"/, "", item)
      gsub(q, "", item)
      if (item != "") print item
    }
    found && /^[[:space:]]*-[[:space:]]/ { sub(/^[[:space:]]*-[[:space:]]*/, ""); emit($0); next }
    found && /^[[:space:]]*(#.*)?$/ { next }
    found { exit }
    index($0, key ":") == 1 {
      value = substr($0, length(key) + 2)
      sub(/[[:space:]]+#.*$/, "", value)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
      if (value == "") { found = 1; next }
      if (substr(value, 1, 1) == "[") {
        gsub(/^\[|\]$/, "", value)
        n = split(value, parts, ",")
        for (i = 1; i <= n; i++) emit(parts[i])
      } else emit(value)
      exit
    }
  ' "$1"
}

# resolve_branching_model <config file> sets BRANCHING_MODEL to `cycle` when the config's branching_model says so, else
# `single` (ODEV-295). The merge-title rules run only on `cycle`.
resolve_branching_model() {
  BRANCHING_MODEL=$(config_list "$1" branching_model | head -n 1 | tr '[:upper:]' '[:lower:]')
  [ "$BRANCHING_MODEL" = cycle ] || BRANCHING_MODEL=single
}

# protected_branches <config file> prints the protected globs, one per line: the config's, else the default.
protected_branches() {
  _rules_list=$(config_list "$1" protected_branches)
  if [ -n "$_rules_list" ]; then printf '%s\n' "$_rules_list"; else printf '%s\n' "$DEFAULT_PROTECTED_BRANCHES"; fi
}

# is_protected <config file> <branch> succeeds when the branch matches a protected glob. Each entry is matched by
# `case`, whose `*` also crosses `/`; an entry with no `*` matches only itself. Read line by line, never word-split:
# an unquoted `cycle/*` would be expanded against the files in the checkout.
# (A here-doc, not a pipe: the loop runs in this shell, so it can return. A `case` inside `$(...)` is also misread
# by the bash 3.2 that is /bin/sh on macOS.)
is_protected() {
  while IFS= read -r _rules_glob; do
    [ -n "$_rules_glob" ] || continue
    # shellcheck disable=SC2254  # the entry is a glob on purpose
    case "$2" in $_rules_glob) return 0 ;; esac
  done <<EOF
$(protected_branches "$1")
EOF
  return 1
}

# --- For the git hooks only -----------------------------------------------------------------------------------------

# rules_config prints the config path of the repo git is running the hook in.
rules_config() {
  printf '%s/.claude/askara-workflow.local.md' "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
}

# warn_config <config file> [prefix]: one stderr line, never a failure, when the config is missing, or, given `prefix`
# after resolve_commit_rules has run, when the config names no issue_prefix (ISSUE_PREFIX_SET is empty). Without the
# file the hooks fall back to the defaults (any uppercase prefix, the default types and protected branches,
# branching_model single) and would otherwise say nothing (ASK-1414). Called by commit-msg on each commit (so once
# per commit of a rebase) and by pre-push on each push.
warn_config() {
  if [ ! -f "$1" ]; then
    printf 'askara-workflow: warning: %s\n' "no .claude/askara-workflow.local.md here, so the git hooks use the defaults: any uppercase issue prefix, the default commit types and protected branches, and branching_model single." >&2
  elif [ "$2" = prefix ] && [ -z "$ISSUE_PREFIX_SET" ]; then
    printf 'askara-workflow: warning: %s\n' ".claude/askara-workflow.local.md names no issue_prefix, so any uppercase issue key passes." >&2
  fi
  return 0
}

# refuse <line>...: print the lines to stderr, prefixed once, and fail the hook.
refuse() {
  printf 'askara-workflow: ' >&2
  printf '%s\n' "$@" >&2
  exit 1
}

# run_local <hook dir> <hook name> [args]: run the repo's own `<hook name>.local` (a check the shared hook does not
# carry, such as askara-nuxt's model-copy check) with the same arguments, and exit with its status. A local hook that
# is there but not executable fails the hook rather than being skipped without a word.
run_local() {
  _rules_local="$1/$2.local"
  shift 2
  [ -e "$_rules_local" ] || exit 0
  [ -x "$_rules_local" ] || refuse "$_rules_local is not executable, so it did not run: chmod +x it."
  exec "$_rules_local" "$@"
}
