# Bash completion for `ws`
# Sourced by ~/.bashrc via bootstrap.sh

_ws_complete() {
  local cur prev words cword
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"

  local subcommands="list status sync refresh help"

  # First arg: subcommand or repo name
  if [[ $COMP_CWORD -eq 1 ]]; then
    # Find the workspace root by walking up from `ws` symlink target
    local ws_bin ws_root
    ws_bin=$(readlink -f "$(command -v ws)" 2>/dev/null) || return 0
    ws_root=$(dirname "$(dirname "$ws_bin")")

    local repos=""
    if [[ -d "$ws_root/projects" ]]; then
      repos=$(cd "$ws_root/projects" && ls -d */ 2>/dev/null | sed 's|/$||' | tr '\n' ' ')
    fi

    COMPREPLY=( $(compgen -W "$subcommands $repos" -- "$cur") )
    return 0
  fi

  # Second arg: --no-cd flag if first arg was a repo
  if [[ $COMP_CWORD -eq 2 ]]; then
    case "$prev" in
      list|ls|status|sync|refresh|help|-h|--help)
        return 0
        ;;
      *)
        COMPREPLY=( $(compgen -W "--no-cd" -- "$cur") )
        ;;
    esac
  fi
}

complete -F _ws_complete ws
