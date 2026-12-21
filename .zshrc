# -----------------------------------------------------------------------------
# Bootstrap
# -----------------------------------------------------------------------------

# If not running interactively, don't do anything
[[ -o interactive ]] || return

# Profile startup with: ZSH_PROFILE=1 zsh -ic zprof
[[ -n ${ZSH_PROFILE:-} ]] && zmodload zsh/zprof

# -----------------------------------------------------------------------------
# Internal helpers
# -----------------------------------------------------------------------------
has() {
  (( $+commands[$1] ))
}

# Regenerate cached shell code when the tool binary is newer
_eval_cache() {
  local name=$1
  shift
  local binary=${commands[$name]}
  [[ -n $binary ]] || return 0

  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/eval-cache"
  local cache_file="$cache_dir/$name.zsh"
  local temp_file

  if [[ ! -s $cache_file || $binary -nt $cache_file ]]; then
    command mkdir -p "$cache_dir" || return 1
    temp_file=$(command mktemp "$cache_file.XXXXXX") || return 1
    if "$binary" "$@" >| "$temp_file" && [[ -s $temp_file ]]; then
      command mv -f "$temp_file" "$cache_file" || {
        command rm -f "$temp_file"
        return 1
      }
    else
      command rm -f "$temp_file"
      print -u2 "Failed to generate Zsh cache for $name"
      return 1
    fi
  fi

  source "$cache_file"
}

function zcompile-many() {
  local f
  for f; do zcompile -R -- "$f".zwc "$f"; done
}

# -----------------------------------------------------------------------------
# Environment
# -----------------------------------------------------------------------------
typeset -U path PATH
path=(
  "$HOME/.opencode/bin"
  "$HOME/.local/bin"
  "$HOME/.nvm/current/bin"
  "/usr/local/go/bin"
  "/opt/nvim-linux-x86_64/bin"
  "${path[@]}"
)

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

if has go && go_path=$(go env GOPATH) && [[ -n ${go_path%%:*} ]]; then
  path=("${go_path%%:*}/bin" "${path[@]}")
fi
unset go_path

# -----------------------------------------------------------------------------
# Shell options
# -----------------------------------------------------------------------------
setopt AUTO_CD              # cd by typing directory name
setopt CORRECT              # autocorrect typos
setopt NO_BEEP
setopt INTERACTIVE_COMMENTS # comments in interactive shell
setopt NO_CLOBBER           # no overwriting existing files with >, use >|
setopt NO_FLOW_CONTROL      # no freezing with ctrl+s

# -----------------------------------------------------------------------------
# History
# -----------------------------------------------------------------------------
setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt INC_APPEND_HISTORY
HISTFILE=~/.zsh/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

# -----------------------------------------------------------------------------
# Keybindings
# -----------------------------------------------------------------------------
bindkey -e
# Ctrl+Right and Ctrl+Left in tmux
bindkey '^[[1;5C' emacs-forward-word
bindkey '^[[1;5D' emacs-backward-word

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
c() {
  if [ "$#" -eq 0 ]; then
    clip
  elif [ "$#" -eq 1 ] && [ -f "$1" ]; then
    clip < "$1"
  else
    "$@" | clip
  fi
}

# TODO: i think it kills the client as well if its on the same machine
kport() {
  kill -9 $(lsof -t -i:"$1")
}

# -----------------------------------------------------------------------------
# Completions
# -----------------------------------------------------------------------------
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' format '%B%d%b'

autoload -Uz compinit && compinit
[[ ~/.zcompdump.zwc -nt ~/.zcompdump ]] || zcompile-many ~/.zcompdump

if has kubectl; then
  alias k='kubectl'
  _eval_cache kubectl completion zsh
fi

_eval_cache flux completion zsh
_eval_cache uv generate-shell-completion zsh

# -----------------------------------------------------------------------------
# Tool integrations
# -----------------------------------------------------------------------------
if has bat && has col; then
  export MANPAGER="sh -c 'col -bx | bat --language=man --style=-numbers --paging=always'"
fi

has atuin && eval "$(atuin init zsh --disable-up-arrow)"
[[ -r "$HOME/_atuin" ]] && source "$HOME/_atuin"

has direnv && eval "$(direnv hook zsh)"

# -----------------------------------------------------------------------------
# Version managers
# -----------------------------------------------------------------------------
# SDKMAN
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"

# Lazy-load NVM on first use
export NVM_DIR="$HOME/.nvm"
export NVM_SYMLINK_CURRENT=true

if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  _load_nvm() {
    unfunction nvm node npm npx
    source "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
    "$@"
  }

  nvm()  { _load_nvm nvm "$@"; }
  node() { _load_nvm node "$@"; }
  npm()  { _load_nvm npm "$@"; }
  npx()  { _load_nvm npx "$@"; }
fi

# -----------------------------------------------------------------------------
# Plugins and prompt
# -----------------------------------------------------------------------------
if [[ ! -e ~/.zsh/zsh-autosuggestions ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git ~/.zsh/zsh-autosuggestions
  zcompile-many ~/.zsh/zsh-autosuggestions/{zsh-autosuggestions.zsh,src/**/*.zsh}
fi

if [[ ! -e ~/.zsh/zsh-syntax-highlighting ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.zsh/zsh-syntax-highlighting
  zcompile-many ~/.zsh/zsh-syntax-highlighting/{zsh-syntax-highlighting.zsh,highlighters/*/*.zsh}
fi
unfunction zcompile-many

ZSH_AUTOSUGGEST_MANUAL_REBIND=1
source ~/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh

source ~/.zsh/prompt.zsh

# zsh-syntax-highlighting should be loaded last
source ~/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
