
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

export EDITOR="nvim"
export VISUAL="nvim"
export MANPAGER='nvim +Man!'
export MANWIDTH='999'

export PATH="$HOME/.local/bin:$PATH"

if [ -f /usr/lib/qt6/plugins/platformthemes/libqt6ct.so ]; then
  export QT_QPA_PLATFORMTHEME=qt6ct
else
  export QT_QPA_PLATFORMTHEME=gtk3
fi

_theme_dir="${XDG_CONFIG_HOME:-$HOME/.config}/theme"
if [ -f "$_theme_dir/starship.toml" ]; then
  export STARSHIP_CONFIG="$_theme_dir/starship.toml"
fi
if [ -f "$_theme_dir/zellij.kdl" ]; then
  export ZELLIJ_CONFIG_FILE="$_theme_dir/zellij.kdl"
fi
if [ -f "$_theme_dir/yazi/theme.toml" ]; then
  export YAZI_CONFIG_HOME="$_theme_dir/yazi"
fi
if [ -f "$_theme_dir/fzf" ]; then
  export FZF_DEFAULT_OPTS_FILE="$_theme_dir/fzf"
fi
unset _theme_dir
