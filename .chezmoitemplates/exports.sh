export XDG_PICTURES_DIR="$HOME/Pictures"
export SDKMAN_DIR="$HOME/.sdkman"

{{- if eq .chezmoi.os "linux" }}

# Use the systemd socket only when no agent was inherited
if [[ -z ${SSH_AUTH_SOCK:-} && -n ${XDG_RUNTIME_DIR:-} && -S "$XDG_RUNTIME_DIR/openssh_agent" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi
{{- end }}
