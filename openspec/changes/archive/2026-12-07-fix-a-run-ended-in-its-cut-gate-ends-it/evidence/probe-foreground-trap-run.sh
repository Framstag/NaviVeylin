#!/usr/bin/env bash
# B: a trapped TERM arriving while a foreground subshell runs.
trap 'printf "TRAP-RAN\n"; exit 143' TERM
printf 'READY\n'
( sleep 20 )
printf 'AFTER-FOREGROUND\n'
