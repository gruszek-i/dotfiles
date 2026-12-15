{{- $macos := eq .chezmoi.os "darwin" -}}
{{- $wsl := and (eq .chezmoi.os "linux") (contains "microsoft" (lower .chezmoi.kernel.osrelease)) -}}
alias nv='nvim'
{{- if $macos }}
alias ls='ls -G'
{{- else }}
alias ls='ls --color=auto'
{{- end }}
alias grep='grep --color=auto'
# TODO: ll color auto etc
alias ll='ls -lah'
alias trd="tr -d '[:space:]'"

# Clipboard
{{- if $macos }}
alias clip='pbcopy'
{{- else if $wsl }}
alias clip='clip.exe'
{{- else }}
alias clip='wl-copy'
{{- end }}
