#!/bin/sh
set -eu
umask 077
set -C
key=$(openssl rand -base64 32)
db=$(openssl rand -hex 32)
redis=$(openssl rand -hex 32)
printf 'APP_KEY=base64:%s\nDB_PASSWORD=%s\nREDIS_PASSWORD=%s\n' "$key" "$db" "$redis" > .env
