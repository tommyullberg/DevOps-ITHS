#!/usr/bin/env bash
# Verifies Waypoint's core link workflow: create (201), read (200), and redirect (302).
# Usage: ./scripts/smoke-test-links.sh https://my-app.azurecontainerapps.io
set -euo pipefail

base_url="${1:?Give the base URL as the first argument}"
base_url="${base_url%/}"
target_url="https://example.com"

echo "Running functional link smoke test against $base_url"

create_response=$(curl --silent --show-error --max-time 45 \
  --write-out "\n%{http_code}" \
  -X POST "$base_url/links" \
  -H "Content-Type: application/json" \
  -d "{\"targetUrl\":\"$target_url\"}")

create_status=$(printf '%s\n' "$create_response" | tail -n 1)
create_body=$(printf '%s\n' "$create_response" | sed '$d')

if [ "$create_status" != "201" ]; then
  echo "FAILED: POST /links returned status $create_status (expected 201)"
  exit 1
fi

code=$(printf '%s\n' "$create_body" | sed -n 's/.*"code"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
if [ -z "$code" ]; then
  echo "FAILED: POST /links response did not contain a link code"
  exit 1
fi
echo "OK: POST /links returned 201 (code: $code)"

get_response=$(curl --silent --show-error --max-time 45 \
  --write-out "\n%{http_code}" \
  "$base_url/links/$code")

get_status=$(printf '%s\n' "$get_response" | tail -n 1)
get_body=$(printf '%s\n' "$get_response" | sed '$d')

if [ "$get_status" != "200" ] || [[ "$get_body" != *"$target_url"* ]]; then
  echo "FAILED: GET /links/$code returned status $get_status or missing targetUrl"
  exit 1
fi
echo "OK: GET /links/$code returned 200 with expected targetUrl"

redirect_response=$(curl --silent --show-error --max-time 45 \
  --write-out "\n%{http_code}" \
  "$base_url/$code")

redirect_status=$(printf '%s\n' "$redirect_response" | tail -n 1)

if [ "$redirect_status" != "302" ]; then
  echo "FAILED: GET /$code returned status $redirect_status (expected 302)"
  exit 1
fi
echo "OK: GET /$code returned 302"

echo "Functional link smoke test passed (3/3 endpoints verified)."
