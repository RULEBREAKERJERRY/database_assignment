#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
state_dir="$project_dir/.local/mysql-native"
mysql_dir="${MYSQL_BASEDIR:-/usr/local/mysql}"

if [[ ! -f "$state_dir/ready" ]]; then
  echo "还未准备本机项目数据库：$state_dir" >&2
  exit 1
fi

if [[ ! -x "$mysql_dir/bin/mysqld" || ! -x "$mysql_dir/bin/mysqladmin" ]]; then
  echo "找不到 MySQL，请将 MYSQL_BASEDIR 设为 MySQL 安装目录。" >&2
  exit 1
fi

mysqladmin=("$mysql_dir/bin/mysqladmin" "--defaults-file=$state_dir/admin.cnf" --connect-timeout=3)
if ! "${mysqladmin[@]}" ping --silent; then
  "$mysql_dir/bin/mysqld" --no-defaults \
    --basedir="$mysql_dir" --datadir="$state_dir/data" \
    --socket="$state_dir/mysql.sock" --pid-file="$state_dir/mysql.pid" \
    --log-error="$state_dir/mysql.err" --bind-address=127.0.0.1 --port=3308 \
    --mysqlx=OFF --default-time-zone=+08:00 --daemonize
  "${mysqladmin[@]}" ping --silent
fi

echo "本机项目数据库已就绪，地址 127.0.0.1:3308，库名 short_video。"
