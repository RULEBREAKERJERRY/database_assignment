#!/usr/bin/env bash
# 按顺序执行 database/ 下的全部脚本。
#
#   ./scripts/init-database.sh          结构 + 种子 + 演示脚本（01—06、10、11、13）
#   ./scripts/init-database.sh --perf   追加造数与性能/高级查询（07、08、09、12）
#
# 已有数据卷只需补装审计时，按 README 单独执行 10_triggers.sql。
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$script_dir/.."

# 从 .env 读取 root 密码，缺失时用 compose 的默认值
if [[ -f .env ]]; then
    # shellcheck disable=SC1091
    set -a; . ./.env; set +a
fi
ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-root_dev}"

mysql_exec() {
    docker compose exec -T mysql \
        mysql -uroot -p"$ROOT_PASSWORD" --default-character-set=utf8mb4 "$@"
}

run_script() {
    local file="$1"
    echo "==> $file"
    mysql_exec < "$file"
}

echo "==> docker compose up -d --wait mysql"
docker compose up -d --wait mysql >/dev/null

# 结构、约束、视图、种子、必做查询、事务演示
for n in 01 02 03 04 05 06; do
    run_script "database/${n}"*.sql
done

run_script database/10_triggers.sql

echo "==> database/13_trigger_demo.sql（预期由触发器拒绝恢复）"
status=0
out="$(mysql_exec < database/13_trigger_demo.sql 2>&1)" || status=$?
printf '%s\n' "$out"
if [[ $status -ne 1 ]] || ! grep -Eq '^ERROR 1644 \(45000\) at line [0-9]+: 已逻辑删除的作品不允许恢复为发布状态$' <<<"$out"; then
    echo "!! 13_trigger_demo.sql 未得到预期的触发器拒绝结果" >&2
    exit 1
fi

# 并发实验脚本只创建测试夹具，不依赖造数数据
run_script database/11_concurrency.sql

if [[ "${1:-}" == "--perf" ]]; then
    for n in 07 08 09 12; do
        run_script "database/${n}"*.sql
    done
else
    echo "==> 跳过 07/08/09/12（造数与性能实验），需要时执行：$0 --perf"
fi

echo "==> 完成"
