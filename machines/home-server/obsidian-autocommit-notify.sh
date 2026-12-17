#!/usr/bin/env bash
set -euo pipefail

base_url=$1
credential=${CREDENTIALS_DIRECTORY:?}/ntfy
stamp=${STATE_DIRECTORY:?}/last-success

now=$(date +%s)
if [[ -f $stamp ]]; then
  last=$(stat -c %Y -- "$stamp")
  if (( now >= last && now - last < 3600 )); then
    echo "Suppressed repeat Obsidian sync alert (1-hour cooldown)."
    exit 0
  fi
fi

mapfile -t values < "$credential"
if [[ ${#values[@]} -ne 2 || ! ${values[0]} =~ ^[A-Za-z0-9_-]{1,64}$ || ! ${values[1]} =~ ^tk_[A-Za-z0-9_-]+$ ]]; then
  echo "Invalid ntfy credential: expected a topic and access token on separate lines." >&2
  exit 1
fi

# Give curl the token over stdin, not in its arguments or environment.
printf 'Authorization: Bearer %s\n' "${values[1]}" |
  curl --disable --silent --show-error --fail --max-time 10 --noproxy "*" \
    --header @- --header "Title: Obsidian sync failed" --header "Tags: warning" \
    --data-binary "The vault could not sync on home-server. Check: journalctl -u obsidian-autocommit.service -n 50 --no-pager" \
    --output /dev/null -- "$base_url/${values[0]}"
touch -- "$stamp"
