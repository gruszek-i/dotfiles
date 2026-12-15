{{ if eq . "early" -}}
# Nix
[[ -r "$HOME/.nix-profile/etc/profile.d/nix.sh" ]] && source "$HOME/.nix-profile/etc/profile.d/nix.sh"

# GHCup
[[ -r "$HOME/.ghcup/env" ]] && source "$HOME/.ghcup/env"

# Atuin
[[ -r "$HOME/.atuin/bin/env" ]] && source "$HOME/.atuin/bin/env"
{{ else if eq . "late" -}}
# SDKMAN
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
{{ end -}}
