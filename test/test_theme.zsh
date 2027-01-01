source "${0:A:h}/lib.zsh"

STATUS='prompt_ssfprompt_vcs_status() { : }'

start_shell "$NO_ASYNC; $LOAD; $STATUS; bindkey -v"
send $'true\e' 0.7
send $'\r'
ask 'print -rP -- "${RPROMPT}"'
assert_eq "[N] is cleared on the next prompt" "${REPLY//$'\e['[0-9]#m/}" ""

start_shell "$NO_ASYNC; $LOAD; $STATUS; bindkey -v
record() { print -rP -- \"\$RPROMPT\" > $WORK/seen }; zle -N record; bindkey -a X record"
send $'true\eX' 0.8
assert_eq "[N] is shown in normal mode" "$(grep -c "\[N\]" "$WORK/seen")" 1

start_shell "$NO_ASYNC
zle-keymap-select() { print called > $WORK/keymap }; zle -N zle-keymap-select
$LOAD; $STATUS; bindkey -v"
send $'true\e' 0.7
assert_eq "an existing zle-keymap-select widget still runs" "$(cat $WORK/keymap 2>/dev/null)" called

start_shell "$NO_ASYNC; $LOAD; prompt off"
ask 'print -r -- "${(M)precmd_functions:#*ssfprompt*}"'
assert_eq "switching theme removes the hooks" "$REPLY" ""
ask 'autoload -Uz add-zle-hook-widget; add-zle-hook-widget -L | grep ssfprompt; [[ $widgets[zle-keymap-select] == *azhw* || -z $widgets[zle-keymap-select] ]] || print stale; zstyle -L | grep ssfprompt'
assert_eq "switching theme removes the widget and vcs_info hook" "$REPLY" ""

start_shell "$NO_ASYNC; $LOAD; $STATUS; prompt ssfprompt"
ask 'hooks=(${(M)precmd_functions:#*ssfprompt*}); print -r -- $#hooks; prompt -h ssfprompt | grep -c "ssfprompt loaded"'
assert_eq "loading twice does not duplicate hooks" "${${(f)REPLY}[1]}" 1
assert_eq "help works" "${${(f)REPLY}[2]}" 1

start_shell "$NO_ASYNC; $LOAD; $STATUS"
ask 'true; print -rP -- "$PROMPT"'
ok_prompt=$REPLY
ask 'false; print -rP -- "$PROMPT"'
assert_eq "the prompt character is red after a failure" \
  "$([[ $REPLY == *$'\e[31m'[%#]* && $ok_prompt != *$'\e[31m'[%#]* ]] && print yes)" yes

start_shell "$NO_ASYNC; $LOAD; $STATUS"
ask 'prompt ssfprompt; prompt -p ssfprompt'
assert_lacks "reloading and previewing print no warnings" "$REPLY" "Not statically registered"

start_shell "$NO_ASYNC; $LOAD; $STATUS; bindkey -v"
capture $'true\e' 0.8
assert_contains "vi-mode on: [N] is drawn" "$REPLY" "[N]"
assert_contains "vi-mode on: the cursor becomes a block" "$REPLY" "^[[1 q"

start_shell "$NO_ASYNC; zstyle ':prompt:ssfprompt' vi-mode off; $LOAD; $STATUS; bindkey -v"
capture $'true\e\r' 1
assert_lacks "vi-mode off: [N] is not drawn" "$REPLY" "[N]"
assert_lacks "vi-mode off: the cursor is left alone" "$REPLY" " q"

start_shell "$NO_ASYNC; $LOAD; $STATUS"
capture $'prompt off\r'
assert_contains "switching theme resets the cursor" "$REPLY" "^[[0 q"

start_shell "$NO_ASYNC; $LOAD; $STATUS; TERM=dumb"
capture $'true\r'
assert_lacks "dumb terminals get no cursor codes" "$REPLY" " q"

finish
