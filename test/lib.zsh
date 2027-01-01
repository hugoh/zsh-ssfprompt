zmodload zsh/zpty
zmodload zsh/datetime

typeset -g ROOT=${${(%):-%x}:A:h:h}
typeset -g WORK=$(mktemp -d "${TMPDIR:-/tmp}/ssfprompt-test.XXXXXX")
WORK=${WORK:A}
typeset -gi FAILURES=0
trap 'zpty -d shell 2>/dev/null; command rm -rf -- "$WORK"' EXIT

assert_eq() {
  if [[ $2 == "$3" ]]; then
    print -r -- "ok - $1"
  else
    print -r -- "not ok - $1: expected [$3], got [$2]"
    FAILURES+=1
  fi
}

finish() { exit $(( FAILURES > 0 )) }

drain() {
  local chunk
  while zpty -r -t shell chunk 2>/dev/null; do :; done
}

pause() {
  local -F deadline=$(( EPOCHREALTIME + $1 ))
  while (( EPOCHREALTIME < deadline )); do
    drain
    sleep 0.05
  done
}

# Sources $1 as startup code in a real interactive shell with the theme on fpath.
start_shell() {
  zpty -d shell 2>/dev/null
  print -r -- "fpath=(${(q)ROOT} \$fpath)
cd ${(q)WORK}
$1
: > ${(q)WORK}/ready" > "$WORK/init.zsh"
  command rm -f "$WORK/ready"
  zpty -b shell env TERM=xterm-256color zsh -d -f -i
  zpty -w shell "source ${(q)WORK}/init.zsh"
  local -i tries=0
  until [[ -e $WORK/ready ]] || (( ++tries > 100 )); do pause 0.05; done
  pause 0.3
}

send() { zpty -w -n shell "$1"; pause "${2:-0.3}" }

# Types $1 and sets REPLY to what the terminal receives, with escapes visible.
capture() {
  local chunk output=
  local -F deadline=$(( EPOCHREALTIME + ${2:-0.6} ))
  drain
  zpty -w -n shell "$1"
  while (( EPOCHREALTIME < deadline )); do
    if zpty -r -t shell chunk 2>/dev/null; then
      output+=$chunk
    else
      sleep 0.02
    fi
  done
  REPLY=${(V)output}
}

assert_contains() { assert_eq "$1" "$([[ $2 == *"$3"* ]] && print found)" found }
assert_lacks() { assert_eq "$1" "$([[ $2 == *"$3"* ]] && print found)" "" }

# Evaluates $1 in the shell under test and sets REPLY to its output.
# Output goes through a file so terminal escapes can't confuse the assertions.
ask() {
  command rm -f "$WORK/answer" "$WORK/answered"
  send "{ $1 } > ${(q)WORK}/answer 2>&1; : > ${(q)WORK}/answered"$'\r' 0.05
  local -i tries=0
  until [[ -e $WORK/answered ]] || (( ++tries > 100 )); do pause 0.05; done
  REPLY=$(<"$WORK/answer")
}

ask_rprompt() { ask 'print -rP -- "$RPROMPT"' }

LOAD='autoload -Uz promptinit && promptinit; prompt ssfprompt'
NO_ASYNC='async() { return 1 }'
