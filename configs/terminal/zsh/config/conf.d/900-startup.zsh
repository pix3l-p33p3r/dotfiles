# fastfetch on every new Kitty window/tab (and top-level non-Kitty shells).
# Skip dumb terminals (Cursor agent, IDE) and nested shells that inherit FASTFETCH_SHOWN.
if [[ -o interactive ]] && [[ "${TERM:-}" != "dumb" ]] && [[ -z "${FASTFETCH_SHOWN:-}" ]] && command -v fastfetch >/dev/null; then
  if [[ -n "${KITTY_WINDOW_ID:-}" || "${SHLVL}" -eq 1 ]]; then
    export FASTFETCH_SHOWN=1
    fastfetch
  fi
fi

# direnv — resolve from PATH each prompt (stock hook bakes /nix/store/... and breaks after GC)
if command -v direnv >/dev/null; then
  _direnv_hook() {
    setopt localoptions localtraps
    if [[ ! -o interactive || $ZSH_SUBSHELL -ne 0 ]]; then
      return
    fi
    local vars
    vars="$(command direnv export zsh)"
    trap -- '' SIGINT
    eval "$vars"
    trap - SIGINT
  }
  typeset -ag precmd_functions
  if (( ! ${precmd_functions[(I)_direnv_hook]} )); then
    precmd_functions=(_direnv_hook $precmd_functions)
  fi
  typeset -ag chpwd_functions
  if (( ! ${chpwd_functions[(I)_direnv_hook]} )); then
    chpwd_functions=(_direnv_hook $chpwd_functions)
  fi
fi

# atuin
command -v atuin >/dev/null && eval "$(atuin init zsh)"

# zoxide - must be last
if command -v zoxide >/dev/null; then
  export _ZO_DOCTOR=0
  eval "$(zoxide init zsh)"
  alias cd="z"
fi
