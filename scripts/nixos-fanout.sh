#!/usr/bin/env bash

set -euo pipefail

task="${1:-test}"

# These are Rex host labels, not SSH hostnames. Add other NixOS hosts here.
hosts=(
  https://matara.tiger-shark.ts.net:7297
  https://melody.tiger-shark.ts.net:7297
  https://wailord.tiger-shark.ts.net:7297
)
session_label=nixos-fanout
command="cd ~/git-repos/dotfiles && git pull && ./x ${task}"

run_on_host() {
  local host=$1 sessions session_id count

  if ! sessions=$(rex -S "$host" ls --json); then
    echo "$host: failed to list Rex sessions" >&2
    return 1
  fi
  if ! count=$(jq -er --arg label "$session_label" '[.sessions[] | select(.label == $label)] | length' <<<"$sessions"); then
    echo "$host: invalid Rex session listing" >&2
    return 1
  fi

  if ((count > 1)); then
    echo "$host: multiple $session_label sessions; refusing to choose" >&2
    return 1
  elif ((count == 0)); then
    if ! rex -S "$host" new "$session_label" --window 'NixOS test' --keep-open --json -- bash -c "$command"; then
      echo "$host: failed to create session" >&2
      return 1
    fi
  else
    session_id=$(jq -er --arg label "$session_label" '.sessions[] | select(.label == $label) | .session_id' <<<"$sessions")
    if ! rex -S "$host" window new -s "$session_id" 'NixOS test' --focus=false --keep-open --json -- bash -c "$command"; then
      echo "$host: failed to create test tab" >&2
      return 1
    fi
  fi
  echo "$host: test launched (check the Rex tab for output and status)"
}

pids=()
for host in "${hosts[@]}"; do
  run_on_host "$host" &
  pids+=("$!")
done

status=0
for pid in "${pids[@]}"; do
  if ! wait "$pid"; then
    status=1
  fi
done
exit "$status"
