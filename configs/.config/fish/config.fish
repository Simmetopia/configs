source ~/.config/fish/aliases.fish

# Meta
set -gx ERL_AFLAG
set -gx fish_user_paths \
    $HOME/.local/bin \
    $HOME/.opencode/bin \
    /usr/local/sbin \
    $HOME/.local/share/npm/bin \
    $HOME/.local/share/bob/nvim-bin \
    $HOME/.config/composer/vendor/bin \
    $HOME/.fly/bin \
    $HOME/.dotnet \
    $HOME/.dotnet/tools \
    $HOME/.fleetctl

set -gx FLYCTL_INSTALL "$HOME/.fly"
set -gx DOTNET_ROOT "$HOME/.dotnet"

set -gx TRILIUM_NEXT_TOKEN_OP_REF "op://work/trilium-etapi-key/credential"
set -gx TRILIUM_NEXT_INBOX_NOTE_ID "VD7yNJin8PFI"

set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx SSH_AUTH_SOCK $HOME/.1password/agent.sock

if status is-interactive
  mise activate fish | source
  op completion fish | source
  starship init fish | source
  /home/simmetopia/.local/share/mise/installs/zoxide/latest/zoxide init fish | source
  eval (scw autocomplete script shell=fish)
else
  mise activate fish --shims | source
end
