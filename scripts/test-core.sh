#!/usr/bin/env bash
# Chạy unit test TimeLimitCore trong Docker (Linux) — dùng trên Windows khi chưa có Mac.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MSYS_NO_PATHCONV=1 docker run --rm -v "$(cygpath -w "$ROOT" 2>/dev/null || echo "$ROOT"):/src" -w /src/Packages/TimeLimitCore swift:5.10 swift test "$@"
