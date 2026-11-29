#!/usr/bin/env bash
# 构建 Linux systemd 服务安装包：deb + rpm。
#
# 依赖：cargo、pnpm、cargo-deb、cargo-generate-rpm。
# 可用环境变量：
#   SKIP_WEB_BUILD=1  跳过 pnpm build（要求 web/dist 已存在）
#   DIST_DIR=...      输出目录，默认 <repo>/dist/linux

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${DIST_DIR:-$ROOT/dist/linux}"

for command in cargo pnpm; do
    if ! command -v "$command" >/dev/null 2>&1; then
        echo "缺少命令: $command" >&2
        exit 1
    fi
done

if ! cargo deb --version >/dev/null 2>&1; then
    echo "缺少 cargo-deb；请执行: cargo install cargo-deb --locked" >&2
    exit 1
fi
if ! cargo generate-rpm --version >/dev/null 2>&1; then
    echo "缺少 cargo-generate-rpm；请执行: cargo install cargo-generate-rpm --locked" >&2
    exit 1
fi

if [[ "${SKIP_WEB_BUILD:-0}" != "1" ]]; then
    if [[ ! -d "$ROOT/web/node_modules" ]]; then
        pnpm --dir "$ROOT/web" install --frozen-lockfile
    fi
    pnpm --dir "$ROOT/web" build
fi

if [[ ! -f "$ROOT/web/dist/index.html" ]]; then
    echo "缺少 web/dist/index.html；先执行 pnpm --dir web build" >&2
    exit 1
fi

cd "$ROOT"
cargo build --release -p solidway
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# deb 与 rpm 的版本字段都不允许 semver 预发布里的 `-`：rpm 用它分隔 Version/Release，
# deb 用它分隔 upstream_version/debian_revision（`0.5.0-rc.1` 会被当成上游 0.5.0 + revision rc.1，
# 从而排在 `0.5.0` 之后）。统一把 `-` 映射成 `~`（0.5.0-rc.1 → 0.5.0~rc.1）：`~` 排序低于
# 任何字符，仍是预发布。稳定版版本号本身不含 `-`，映射后原样不变。
version="$(./scripts/check-release-version.sh)"
# `-1` 是 deb 的 Debian revision，与 cargo-deb 的默认值保持一致。
deb_version="${version//-/\~}-1"
rpm_version="${version//-/\~}"

cargo deb -p solidway --no-build --no-dbgsym --deb-version "$deb_version" --output "$DIST_DIR"
cargo generate-rpm -p crates/solidway --output "$DIST_DIR" \
    --set-metadata "version = \"$rpm_version\""

# 产物名带 OS 标记，便于在 Release 资产列表里一眼辨认（deb 在最后一个 `_` 前插入，
# rpm 在最后一个 `.` 前插入）。deb/rpm 的包内元数据不受文件名影响。
for file in "$DIST_DIR"/solidway_*.deb; do
    [[ -f "$file" ]] || continue
    dir="$(dirname "$file")"
    name="$(basename "$file" .deb)"
    mv -f "$file" "$dir/${name%_*}_linux_${name##*_}.deb"
done
for file in "$DIST_DIR"/solidway-*.rpm; do
    [[ -f "$file" ]] || continue
    dir="$(dirname "$file")"
    name="$(basename "$file" .rpm)"
    mv -f "$file" "$dir/${name%.*}.linux.${name##*.}.rpm"
done

echo
echo "生成完成："
find "$DIST_DIR" -maxdepth 1 -type f \( -name '*.deb' -o -name '*.rpm' \) -printf '  %p\n' | sort
