source "${0:A:h}/lib.zsh"

start_shell 'zstyle ":prompt:ssfprompt" vi-mode off; async() { : }; async_register_callback() { : }
async_start_worker() { calls+=(start) }; async_stop_worker() { calls+=(stop) }
async_job() { calls+=(job) }
'"$LOAD"
ask 'calls=(); $precmd_functions[(r)prompt_ssfprompt_*precmd]; print -r -- $calls'
assert_eq "a pending lookup is dropped before a new one starts" "$REPLY" "stop start job"

async_lib=
# Homebrew installs the library as `async`; its repository has `async.zsh`.
for candidate in {${ZSH_ASYNC_DIR:-/nonexistent},${^fpath},/opt/homebrew/share/zsh/site-functions}/async{,.zsh}(N); do
  async_lib=$candidate
  break
done
if [[ -z $async_lib ]]; then
  if [[ -n ${CI:-} ]]; then
    assert_eq "zsh-async is available in CI" missing installed
    finish
  fi
  print "skip - zsh-async not installed: real worker tests"
  finish
fi

mkdir "$WORK/first" "$WORK/second" "$WORK/norepo"
STATUS='prompt_ssfprompt_vcs_status() {
  case $PWD in
    */first) sleep 0.6; print first ;;
    */second) sleep 1.2; print second ;;
    */norepo) sleep 1.2 ;;
  esac
}'
for target expected in second second norepo ''; do
  start_shell "source ${(q)async_lib}; $LOAD; $STATUS"
  send $'cd '"$WORK"$'/first\r' 0.2
  send $'cd '"$WORK/$target"$'\r' 2.2
  ask_rprompt
  assert_eq "slow lookup from the previous directory is ignored ($target)" "$REPLY" "$expected"
done

finish
