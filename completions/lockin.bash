# bash completion for lockin

_lockin() {
  local cur prev words cword
  if declare -F _init_completion >/dev/null; then
    _init_completion || return
  else
    cur=${COMP_WORDS[COMP_CWORD]}
    prev=${COMP_WORDS[COMP_CWORD - 1]}
    words=("${COMP_WORDS[@]}")
    cword=$COMP_CWORD
  fi

  # "-p <name>" on the command line, so lists come from that profile
  local profile=() i
  for ((i = 1; i < cword - 1; i++)); do
    [[ ${words[i]} == -p || ${words[i]} == --profile ]] && profile=(-p "${words[i + 1]}")
  done

  _lockin_reply() { # $@ = candidates, one per line
    local IFS=$'\n'
    mapfile -t COMPREPLY < <(compgen -W "$*" -- "$cur")
  }
  _lockin_values() {
    lockin "${profile[@]}" __complete "$1" 2>/dev/null
  }

  case "$prev" in
    -p | --profile)
      _lockin_reply "default" "$(_lockin_values profiles)"
      return
      ;;
    -t | --tag)
      _lockin_reply "$(_lockin_values tags)"
      return
      ;;
  esac

  # first word that isn't an option is the command, the rest are its arguments
  local cmd="" args=()
  for ((i = 1; i < cword; i++)); do
    case ${words[i]} in
      -p | --profile | -t | --tag) ((i++)) ;;
      -*) ;;
      *) if [[ -z $cmd ]]; then cmd=${words[i]}; else args+=("${words[i]}"); fi ;;
    esac
  done

  case "$cmd" in
    "" | [0-9]*) # no command yet, or a session like "lockin 25 ..."
      if [[ $cur == -* ]]; then
        _lockin_reply -w --web -a --apps -A --all -P --pomodoro -t --tag -p --profile --version
      elif [[ -z $cmd ]]; then
        _lockin_reply add rm list edit find profile stats unblock doctor help
      fi
      ;;
    add) ((${#args[@]} == 0)) && _lockin_reply site app ;;
    rm | remove)
      if ((${#args[@]} == 0)); then
        _lockin_reply site app
      elif [[ ${args[0]} == site ]]; then
        _lockin_reply "$(_lockin_values sites)"
      elif [[ ${args[0]} == app ]]; then
        _lockin_reply "$(_lockin_values apps)"
      fi
      ;;
    edit) ((${#args[@]} == 0)) && _lockin_reply sites apps ;;
    profile | profiles)
      if ((${#args[@]} == 0)); then
        _lockin_reply list new rm
      elif [[ ${args[0]} == rm ]]; then
        _lockin_reply "$(_lockin_values profiles)"
      fi
      ;;
    stats) [[ $cur == -* ]] && _lockin_reply -t --tag ;;
  esac
}

complete -F _lockin lockin
