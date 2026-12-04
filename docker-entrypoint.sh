#!/bin/sh
set -eu

: "${TELEGRAM_API_ID:?TELEGRAM_API_ID is required}"
: "${TELEGRAM_API_HASH:?TELEGRAM_API_HASH is required}"

# Intentionally do not pass --local. This deployment uses standard Bot API
# file semantics so your backend can download files over HTTPS.
exec /usr/local/bin/telegram-bot-api \
  --http-ip-address=0.0.0.0 \
  --http-port=8081 \
  --dir=/var/lib/telegram-bot-api \
  --temp-dir=/tmp/telegram-bot-api
