# -----------------------------------------------------------------------------
# Bootstrap
# -----------------------------------------------------------------------------

# If not running interactively, don't do anything
[[ -n $PS1 ]] || return

has() {
  command -v "$1" &>/dev/null
}

# -----------------------------------------------------------------------------
# Environment
# -----------------------------------------------------------------------------
for bin_dir in "$HOME/.local/bin" "$HOME/.opencode/bin"; do
  [[ ":$PATH:" == *":$bin_dir:"* ]] || PATH="$bin_dir${PATH:+:$PATH}"
done
unset bin_dir
export PATH

export XDG_PICTURES_DIR="$HOME/Pictures"
export SDKMAN_DIR="$HOME/.sdkman"

# Use the systemd socket only when no agent was inherited
if [[ -z ${SSH_AUTH_SOCK:-} && -n ${XDG_RUNTIME_DIR:-} && -S "$XDG_RUNTIME_DIR/openssh_agent" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi

# Nix
[[ -r "$HOME/.nix-profile/etc/profile.d/nix.sh" ]] && source "$HOME/.nix-profile/etc/profile.d/nix.sh"

# GHCup
[[ -r "$HOME/.ghcup/env" ]] && source "$HOME/.ghcup/env"

# Atuin
[[ -r "$HOME/.atuin/bin/env" ]] && source "$HOME/.atuin/bin/env"

# -----------------------------------------------------------------------------
# Readline and keybindings
# -----------------------------------------------------------------------------
bind 'set show-all-if-ambiguous on'      # List matches without ringing the bell
bind 'TAB:menu-complete'                 # Cycle through matches
bind 'set mark-symlinked-directories on'
bind 'set colored-stats on'

# -----------------------------------------------------------------------------
# Aliases and functions
# -----------------------------------------------------------------------------
alias nv='nvim'
alias ls='ls --color=auto'
alias grep='grep --color=auto'
# TODO: ll color auto etc
alias ll='ls -lah'
alias trd="tr -d '[:space:]'"

# Clipboard
alias clip='wl-copy'
alias ..='cd ..'

c() {
  if [ "$#" -eq 0 ]; then
    clip
  elif [ "$#" -eq 1 ] && [ -f "$1" ]; then
    clip < "$1"
  else
    "$@" | clip
  fi
}

# -----------------------------------------------------------------------------
# Completions
# -----------------------------------------------------------------------------
[[ -f /usr/share/bash-completion/bash_completion ]] &&
  . /usr/share/bash-completion/bash_completion

if has kubectl; then
  alias k='kubectl'
  if ! declare -F __start_kubectl >/dev/null; then
    source <(kubectl completion bash)
  fi
  declare -F __start_kubectl >/dev/null && complete -F __start_kubectl k
fi

has flux && . <(flux completion bash)
has uv && eval "$(uv generate-shell-completion bash)"

# -----------------------------------------------------------------------------
# Prompt and integrations
# -----------------------------------------------------------------------------

# Load the prompt before Atuin installs its hooks.
# env var needed for standalone bashrc build on dist branch
# modified prompt from https://github.com/riobard/bash-powerline?tab=readme-ov-file

## Uncomment to disable git info
#POWERLINE_GIT=0

__powerline() {
  # Colors
  COLOR_RESET='\[\033[m\]'
  COLOR_CWD=${COLOR_CWD:-'\[\033[0;34m\]'}         # blue
  COLOR_GIT=${COLOR_GIT:-'\[\033[0;36m\]'}         # cyan
  COLOR_SUCCESS=${COLOR_SUCCESS:-'\[\033[0;32m\]'} # green
  COLOR_FAILURE=${COLOR_FAILURE:-'\[\033[0;31m\]'} # red
  COLOR_VENV='\033[01;38;05;15m'

  # Symbols
  SYMBOL_GIT_BRANCH=${SYMBOL_GIT_BRANCH:-⑂}
  SYMBOL_GIT_MODIFIED=${SYMBOL_GIT_MODIFIED:-*}
  SYMBOL_GIT_PUSH=${SYMBOL_GIT_PUSH:-↑}
  SYMBOL_GIT_PULL=${SYMBOL_GIT_PULL:-↓}

  if [[ -z "$PS_SYMBOL" ]]; then
    case "$(uname)" in
    Darwin) PS_SYMBOL='' ;;
    Linux) PS_SYMBOL='$' ;;
    *) PS_SYMBOL='%' ;;
    esac
  fi

  __git_info() {
    [[ $POWERLINE_GIT = 0 ]] && return # disabled
    hash git 2>/dev/null || return     # git not found
    local git_eng="env LANG=C git"     # force git output in English to make our work easier

    # get current branch name
    local ref=$($git_eng symbolic-ref --short HEAD 2>/dev/null)

    if [[ -n "$ref" ]]; then
      # prepend branch symbol
      ref=$SYMBOL_GIT_BRANCH$ref
    else
      # get tag name or short unique hash
      ref=$($git_eng describe --tags --always 2>/dev/null)
    fi

    [[ -n "$ref" ]] || return # not a git repo

    local marks

    # scan first two lines of output from `git status`
    while IFS= read -r line; do
      if [[ $line =~ ^## ]]; then # header line
        [[ $line =~ ahead\ ([0-9]+) ]] && marks+=" $SYMBOL_GIT_PUSH${BASH_REMATCH[1]}"
        [[ $line =~ behind\ ([0-9]+) ]] && marks+=" $SYMBOL_GIT_PULL${BASH_REMATCH[1]}"
      else # branch is modified if output contains more lines after the header line
        marks="$SYMBOL_GIT_MODIFIED$marks"
        break
      fi
    done < <($git_eng status --porcelain --branch 2>/dev/null) # note the space between the two <

    # print the git branch segment without a trailing newline
    printf " $ref$marks"
  }

  ps1() {
    # Check the exit code of the previous command and display different
    # colors in the prompt accordingly.
    if [ $? -eq 0 ]; then
      local symbol="$COLOR_SUCCESS $PS_SYMBOL $COLOR_RESET"
    else
      local symbol="$COLOR_FAILURE $PS_SYMBOL $COLOR_RESET"
    fi

    local cwd="$COLOR_CWD\w$COLOR_RESET"
    # Bash by default expands the content of PS1 unless promptvars is disabled.
    # We must use another layer of reference to prevent expanding any user
    # provided strings, which would cause security issues.
    # POC: https://github.com/njhartwell/pw3nage
    # Related fix in git-bash: https://github.com/git/git/blob/9d77b0405ce6b471cb5ce3a904368fc25e55643d/contrib/completion/git-prompt.sh#L324

    if [[ -n $VIRTUAL_ENV ]]; then
      local venv_path="$COLOR_VENV($(basename $VIRTUAL_ENV)) $COLOR_RESET"
    else
      local venv_path=""
    fi

    if shopt -q promptvars; then
      __powerline_git_info="$(__git_info)"
      local git="$COLOR_GIT\${__powerline_git_info}$COLOR_RESET"
    else
      # promptvars is disabled. Avoid creating unnecessary env var.
      local git="$COLOR_GIT$(__git_info)$COLOR_RESET"
    fi

    local user="$COLOR_GIT\u$COLOR_RESET"
    local host="$COLOR_GIT\h$COLOR_RESET"
    local monkey="$COLOR_GIT@$COLOR_RESET"

    PS1="$venv_path$user$monkey$host $cwd$git$symbol"
  }

  PROMPT_COMMAND="ps1${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
}

__powerline
unset __powerline
if has atuin; then
  [[ -f ~/.bash-preexec.sh ]] && source ~/.bash-preexec.sh
  eval "$(atuin init bash --disable-up-arrow)"
fi

# -----------------------------------------------------------------------------
# Version managers
# -----------------------------------------------------------------------------
# SDKMAN
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
