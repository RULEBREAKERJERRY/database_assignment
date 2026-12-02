#!/usr/bin/env bash
set -euo pipefail
script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$script_dir/../backend"

if [[ -f "$script_dir/../.local/mysql-native/ready" ]]; then
  export DB_PORT="${DB_PORT:-3308}"
fi

if [[ -z "${JAVA_HOME:-}" ]] && command -v /usr/libexec/java_home >/dev/null 2>&1; then
  export JAVA_HOME="$(/usr/libexec/java_home -v 11)"
fi

mvn spring-boot:run

