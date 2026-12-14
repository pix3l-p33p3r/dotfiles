# Catppuccin Mocha palette for terminals that do not ship their own theme.
# Kitty already loads mocha from kitty.conf; skip it so this does not override that.
if [[ -n ${KITTY_WINDOW_ID:-} || ${TERM:-} == *kitty* ]]; then
  return 0
fi

printf '\033]10;#cdd6f4\007' # foreground
printf '\033]11;#1e1e2e\007' # background
printf '\033]12;#f5e0dc\007' # cursor
printf '\033]4;0;#45475a\007'
printf '\033]4;1;#f38ba8\007'
printf '\033]4;2;#a6e3a1\007'
printf '\033]4;3;#f9e2af\007'
printf '\033]4;4;#89b4fa\007'
printf '\033]4;5;#cba6f7\007'
printf '\033]4;6;#94e2d5\007'
printf '\033]4;7;#bac2de\007'
printf '\033]4;8;#585b70\007'
printf '\033]4;9;#f38ba8\007'
printf '\033]4;10;#a6e3a1\007'
printf '\033]4;11;#f9e2af\007'
printf '\033]4;12;#89b4fa\007'
printf '\033]4;13;#f5c2e7\007'
printf '\033]4;14;#89dceb\007'
printf '\033]4;15;#cdd6f4\007'
