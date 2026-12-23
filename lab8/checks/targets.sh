#!/bin/sh
# HR's morning list (security team, Ines): accounts, addresses and nights of
# wrong passwords, from the collector's record, plus the logins the gate
# refused as too large and the guesses its limit slowed down.
# Run from the project folder: sh checks/targets.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

P="$(basename "$(pwd)")"   # stack name = project folder name
KEPT=$(docker exec "$P"-collector-1 grep 'POST /login ' /evidence/gate.log)
WRONG=$(echo "$KEPT" | grep '" 401 ')
echo "wrong passwords per account:"
echo "$WRONG" | grep -o 'user=[^ ]*' | sort | uniq -c
echo "wrong passwords per address:"
echo "$WRONG" | grep -o 'gate: [0-9.]*' | sort | uniq -c
echo "wrong passwords per night (UTC):"
echo "$WRONG" | cut -c1-10 | sort | uniq -c
echo "logins refused at the gate as too large: $(echo "$KEPT" | grep -c '" 413 ')"
echo "guesses slowed down by the limit: $(echo "$KEPT" | grep -c 'limit=REJECTED')"
