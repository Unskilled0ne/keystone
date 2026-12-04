#!/usr/bin/env bash
# Run the keystone JWT-secret-strength proof in a pinned Python image (real PyJWT
# HMAC verification powers the offline crack).
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w python:3.12-slim sh -c '
  pip install -q -r requirements.txt >/dev/null 2>&1
  python3 tests/test_keystone.py
'
