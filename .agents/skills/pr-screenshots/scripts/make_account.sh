#!/usr/bin/env bash
# ABOUTME: Mints a throwaway Nostr account on a LOCAL relay only, so the app has someone to message or view.
# ABOUTME: Usage: bash make_account.sh "Display Name" [relay]; prints the npub. The secret is written to $SCRATCH/keys/<pubkey>.sec.
set -euo pipefail
# The key file is only for this user, even under the /tmp fallback.
umask 077

NAME="${1:?usage: make_account.sh \"Display Name\" [relay]}"
RELAY="${2-ws://localhost:47777}"
# Test accounts must never leave this machine.
[[ "$RELAY" =~ ^ws://(localhost|127\.0\.0\.1):[0-9]+/?$ ]] \
  || { echo "error: '$RELAY' is not on this machine; pass ws://localhost:<port>" >&2; exit 1; }
KEY_DIR="${SCRATCH:?set SCRATCH to the scratch folder for this run, see SKILL.md}/keys"
mkdir -p "$KEY_DIR"

SECRET=$(nak key generate)
PUBKEY=$(printf '%s\n' "$SECRET" | nak key public)
NPUB=$(nak encode npub "$PUBKEY")
echo "$SECRET" > "$KEY_DIR/$PUBKEY.sec"

PROFILE=$(python3 -c 'import json, sys; print(json.dumps({"name": sys.argv[1], "display_name": sys.argv[1]}))' "$NAME")
# Deliberately no kind 10050: an inbox relay of ws://localhost is refused by the app,
# so DMs to it fail. With none advertised, DMs fall back to the local relay.
# nak reads an event from stdin whenever stdin is a pipe, so close it, and the
# perl alarm covers an OK the relay never sends.
# The secret goes in through the environment, not the command line ps shows.
NOSTR_SECRET_KEY="$SECRET" perl -e 'alarm 30; exec @ARGV' nak event -k 0 -c "$PROFILE" "$RELAY" < /dev/null > /dev/null
echo "$NPUB"
