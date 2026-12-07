#!/usr/bin/env bash
# A: start B, signal it while its foreground subshell runs, and report how long B lived.
start=$(date +%s)
bash /home/tim/projects/NaviVeylin/.pi/issue-loop/items/1266/scratch/probe-b.sh > /home/tim/projects/NaviVeylin/.pi/issue-loop/items/1266/scratch/probe-b.out 2>&1 &
b=$!
sleep 1
kill -TERM "$b" 2>/dev/null
wait "$b" 2>/dev/null
printf 'elapsed=%s s\n' "$(( $(date +%s) - start ))"
sed -e 's/^/ b: /' /home/tim/projects/NaviVeylin/.pi/issue-loop/items/1266/scratch/probe-b.out
