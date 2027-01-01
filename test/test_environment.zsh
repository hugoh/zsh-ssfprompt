source "${0:A:h}/lib.zsh"

STATUS='prompt_ssfprompt_vcs_status() { print STATUS }'

start_shell "$NO_ASYNC; $LOAD; $STATUS; setopt nounset"
capture $'true\r'
assert_lacks "nounset causes no errors" "$REPLY" "parameter not set"
assert_contains "nounset still shows the status" "$REPLY" STATUS

print -r -- '#!/bin/sh' > "$WORK/async"
chmod +x "$WORK/async"
start_shell "path=(${(q)WORK} \$path); $LOAD; $STATUS"
capture $'true\r'
assert_lacks "an unrelated async command causes no errors" "$REPLY" "command not found"
assert_contains "an unrelated async command still shows the status" "$REPLY" STATUS

finish
