#!/bin/sh
pattern='^[^ ]*quickshell --no-duplicate --config hypr-settings$'

if pgrep -f "$pattern" >/dev/null 2>&1; then
  pkill -f "$pattern" >/dev/null 2>&1
else
  setsid -f quickshell --no-duplicate --config hypr-settings >/dev/null 2>&1
fi
