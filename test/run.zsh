#!/usr/bin/env zsh
# Each file uses its own shell and temp directory, so they run side by side.
typeset -A files
for file in "${0:A:h}"/test_*.zsh; do
  zsh -f "$file" &
  files[$!]=${file:t}
done

typeset -a failed
for pid name in ${(kv)files}; do
  wait $pid || failed+=($name)
done

if (( $#failed )); then
  print -u2 -r -- "FAILED: $failed"
  exit 1
fi
print "All tests passed."
