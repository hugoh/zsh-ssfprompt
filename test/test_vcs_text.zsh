source "${0:A:h}/lib.zsh"

FORMATS='zstyle ":vcs_info:*" enable git; zstyle ":vcs_info:*:*" formats "%b"'

make_repo() {
  git init -q "$WORK/$1"
  git -C "$WORK/$1" symbolic-ref HEAD "refs/heads/$2"
  git -C "$WORK/$1" -c user.name=t -c user.email=t@example.com \
    -c commit.gpgsign=false commit -q --allow-empty -m x
}

make_repo evil 'x$(pwd|tee>PWNED)'
make_repo percent 'a%F{red}b%n'

start_shell "$NO_ASYNC; $FORMATS; $LOAD; cd evil"
ask_rprompt
assert_eq "sync: branch name is shown literally" "$REPLY" 'x$(pwd|tee>PWNED)'
assert_eq "sync: branch name is not executed" "$(print -l $WORK/evil/PWNED(N))" ""

# Stands in for zsh-async: runs the job immediately and hands over its output.
FAKE_ASYNC='async() { : }; async_start_worker() { : }; async_stop_worker() { : }
async_register_callback() { callback=$2 }
async_job() { shift; local out=$("$@"); $callback job 0 "$out" }'
start_shell "$FAKE_ASYNC; $FORMATS; $LOAD; cd evil"
ask_rprompt
assert_eq "async: branch name is shown literally" "$REPLY" 'x$(pwd|tee>PWNED)'
assert_eq "async: branch name is not executed" "$(print -l $WORK/evil/PWNED(N))" ""

start_shell "$NO_ASYNC; $FORMATS; $LOAD; cd percent"
ask_rprompt
assert_eq "percent signs in branch names are literal" "$REPLY" 'a%F{red}b%n'

start_shell "$NO_ASYNC; $LOAD; vcs_info() { vcs_info_msg_0_='a\\tb\\cd' }"
ask_rprompt
assert_eq "backslashes in status are literal" "$REPLY" 'a\tb\cd'

start_shell "$NO_ASYNC; prompt_ssfprompt_vcs_status() { print MINE }; $LOAD"
ask_rprompt
assert_eq "status override defined before loading is kept" "$REPLY" MINE

start_shell "$NO_ASYNC; $LOAD; prompt_ssfprompt_vcs_status() { print MINE }"
ask_rprompt
assert_eq "status override defined after loading is used" "$REPLY" MINE

finish
