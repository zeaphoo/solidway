# Changelog

本项目的所有重要变更记录在此文件，每条记录**先中文、后英文**（English follows each Chinese entry）。

格式遵循 [Keep a Changelog](https://keepachangelog.com/) 1.1.0，版本号遵循
[语义化版本](https://semver.org/lang/zh-CN/)。每个版本的条目由 `scripts/release-notes.sh`
抽取为对应 GitHub Release 的正文（发布闸门会校验该版本条目存在）。

## [Unreleased]

## [0.6.0] - 2026-11-29

首个 0.6 稳定版；与 `0.5.0-rc.3` 相比无代码变更（内容相同，版本号从预发布转为正式版）。
First stable 0.6 release; no code changes since `0.5.0-rc.3` (same content, promoted from pre-release to stable).

### Added

- **`last_used`（最后使用优先）选号策略**：同一会话复用上次成功承载的 Provider（仅同档位内生效），未命中回退轮询。会话记录在**所有**策略下写入，但只有该策略读取 —— 轮询、时延、吞吐、综合加权一律不再受它影响。
  **`last_used` selection strategy**: a session reuses the provider that served it successfully last time (only within the same tier), falling back to round-robin on a miss. Session records are written under **all** strategies but read only by this one — round-robin, latency, throughput and weighted auto are no longer affected by them.
- **`throughput`（吞吐优先）选号策略与指标**：数据面内存新增「输出 token 速度」EWMA（`output_tokens ÷ (总耗时 − 首字节耗时)`，仅生成端点且 `output_tokens > 0` 时采样），参与打分并新增兜底值 `defaults.defaultTokensPerSec`（默认 30）；策略与指标表都新增对应列（`token/s`）。
  **`throughput` selection strategy and metric**: the data plane now keeps an in-memory EWMA of output token speed (`output_tokens ÷ (total latency − time to first byte)`, sampled only on generation endpoints with `output_tokens > 0`). It feeds scoring, adds a fallback `defaults.defaultTokensPerSec` (default 30), and both the strategy and metrics tables gain a `token/s` column.
- **路由会话记录接口**：`GET /api/routes/{id}/affinity`（未过期记录）与 `DELETE /api/routes/{id}/affinity`（可按模型 + 会话清除），控制台「选号策略」区块下新增会话记录列表与清除操作。
  **Route affinity (session record) API**: `GET /api/routes/{id}/affinity` (non-expired records) and `DELETE /api/routes/{id}/affinity` (clear by model + session). The console's selection-strategy panel gains a record list and a clear action.

### Changed

- **选号策略集改为 5 值**：`round_robin` / `last_used` / `latency` / `throughput` / `auto`；`weights.throughput` 由「必须为 0」改为 `[0, 1]` 可配置；`auto` 默认权重改为可用性 0.5 / 时延 0.25 / 吞吐 0.25。控制台策略按钮同步为五项，指标表新增 `token/s` 列。
  **Selection strategy set is now 5 values**: `round_robin` / `last_used` / `latency` / `throughput` / `auto`. `weights.throughput` changed from "must be 0" to a configurable `[0, 1]`; `auto` defaults are now availability 0.5 / latency 0.25 / throughput 0.25. Console buttons follow the five values and the metrics table gains a `token/s` column.
- **指标表状态列拆分**：原「状态」列把指标新鲜度与健康状态合成一格（陈旧会盖住健康态），现拆为「指标状态」（新鲜 / 陈旧 / 无样本）与「健康」（正常 / 冷却中 / 已退役）两列。
  **Metrics table status column split**: the former single status cell mixed metric freshness with health (a stale metric hid an unhealthy provider). It is now two columns — metrics state (fresh / stale / no samples) and health (healthy / cooling down / retired).
- **许可证改为 Apache-2.0**：由 AGPL-3.0-only 改为 Apache-2.0（宽松许可、含明确专利授权；不再有「把修改版作为网络服务提供须开源」的义务）。新增仓库根 `NOTICE`，deb / rpm 包与 Windows 便携版说明同步更新；`Cargo.toml` 的 `license` 字段改为 `Apache-2.0`。
  **License changed to Apache-2.0**: from AGPL-3.0-only to Apache-2.0 (permissive, with an explicit patent grant; the obligation to open-source modified versions offered as a network service is gone). A repo-root `NOTICE` was added, deb/rpm packages and the Windows portable readme were updated accordingly, and `Cargo.toml`'s `license` field is now `Apache-2.0`.

### Fixed

- **高优先级 Provider 被会话粘性永久晾置**：粘性命中的凭据此前无条件置顶，导致高档位首次失败后会话被固定在低档位（TTL 24 小时且跨重启恢复），高档位再不被尝试。现会话记录只在当前候选最高档位内生效，跨档位命中被忽略（条目保留），高档位恢复后自动重新优先。
  **High-tier providers starved by session stickiness**: a stickiness hit used to be pinned unconditionally, so after the first failure in a high tier the session stayed on the lower tier (24h TTL, restored across restarts) and the high tier was never tried again. Session records now only apply within the highest tier among the current candidates; cross-tier hits are ignored (the entry is kept) and the high tier returns to priority as soon as it recovers.
- **`round_robin` 不再使用会话记录**：默认策略的行为回到「纯档位 + 档内轮询」。
  **`round_robin` no longer uses session records**: the default strategy is back to "tier priority + in-tier round-robin".
- **图表 Y 轴刻度被裁切 / 字号偏大**：用量趋势图的 Y 轴原先用负的 `margin.left` 抵消内边距、并给轴固定偏窄的宽度，三位数以上（如 `3.68M`、`1.0K`）被容器裁掉首字符；现去掉负留白、轴宽改为按刻度实测（`width="auto"`），刻度字号统一为 11px。
  **Usage chart Y-axis ticks clipped / font too large**: the axis used a negative `margin.left` to cancel padding plus a fixed narrow width, so three-digit values (e.g. `3.68M`, `1.0K`) lost their first character. The negative margin is gone, the axis width is measured from the ticks (`width="auto"`), and the tick font is unified at 11px.
- **客户端 deb 版本号未改成 `~`**：Tauri bundler 把 `0.5.0-rc.2` 原样写进 deb 的 `Version`，dpkg 会拆成上游 `0.5.0` + revision `rc.2`，排序反而高于正式版（apt 拒绝降级）。现由 `scripts/package-linux-app.sh` 在重写包名时一并把 `-` 改成 `~`（`0.5.0~rc.2`）并校验；服务包的 deb / rpm 也改为由 `scripts/package-linux.sh` 显式映射（不再依赖 `cargo-deb` 的隐式转换）。
  **Client deb version not written with `~`**: the Tauri bundler wrote `0.5.0-rc.2` verbatim into the deb `Version`, which dpkg splits into upstream `0.5.0` + revision `rc.2`, sorting *above* the stable release (apt then refuses the downgrade). `scripts/package-linux-app.sh` now rewrites `-` to `~` (`0.5.0~rc.2`) while renaming the package and verifies the result; the service package's deb/rpm are likewise mapped explicitly by `scripts/package-linux.sh` instead of relying on cargo-deb's implicit conversion.

### Removed

- **`uptime`（可用性优先）选号策略已删除**：语义并入 `auto`（`w_uptime` 默认 0.5）。存量路由由迁移 `0002_selection_strategy_redesign.sql` 改写为 `auto`；写入接口对 `uptime` 返回 422 并提示改用 `auto`。
  **`uptime` selection strategy removed**: its semantics merged into `auto` (`w_uptime` defaults to 0.5). Existing routes are rewritten to `auto` by migration `0002_selection_strategy_redesign.sql`; the write API returns 422 for `uptime` and suggests `auto`.

## [0.5.0-rc.3] - 2026-11-29

### Added

- **`last_used`（最后使用优先）选号策略**：同一会话复用上次成功承载的 Provider（仅同档位内生效），未命中回退轮询。会话记录在**所有**策略下写入，但只有该策略读取 —— 轮询、时延、吞吐、综合加权一律不再受它影响。
  **`last_used` selection strategy**: a session reuses the provider that served it successfully last time (only within the same tier), falling back to round-robin on a miss. Session records are written under **all** strategies but read only by this one — round-robin, latency, throughput and weighted auto are no longer affected by them.
- **`throughput`（吞吐优先）选号策略与指标**：数据面内存新增「输出 token 速度」EWMA（`output_tokens ÷ (总耗时 − 首字节耗时)`，仅生成端点且 `output_tokens > 0` 时采样），参与打分并新增兜底值 `defaults.defaultTokensPerSec`（默认 30）；策略与指标表都新增对应列（`token/s`）。
  **`throughput` selection strategy and metric**: the data plane now keeps an in-memory EWMA of output token speed (`output_tokens ÷ (total latency − time to first byte)`, sampled only on generation endpoints with `output_tokens > 0`). It feeds scoring, adds a fallback `defaults.defaultTokensPerSec` (default 30), and both the strategy and metrics tables gain a `token/s` column.
- **路由会话记录接口**：`GET /api/routes/{id}/affinity`（未过期记录）与 `DELETE /api/routes/{id}/affinity`（可按模型 + 会话清除），控制台「选号策略」区块下新增会话记录列表与清除操作。
  **Route affinity (session record) API**: `GET /api/routes/{id}/affinity` (non-expired records) and `DELETE /api/routes/{id}/affinity` (clear by model + session). The console's selection-strategy panel gains a record list and a clear action.

### Changed

- **选号策略集改为 5 值**：`round_robin` / `last_used` / `latency` / `throughput` / `auto`；`weights.throughput` 由「必须为 0」改为 `[0, 1]` 可配置；`auto` 默认权重改为可用性 0.5 / 时延 0.25 / 吞吐 0.25。控制台策略按钮同步为五项，指标表新增 `token/s` 列。
  **Selection strategy set is now 5 values**: `round_robin` / `last_used` / `latency` / `throughput` / `auto`. `weights.throughput` changed from "must be 0" to a configurable `[0, 1]`; `auto` defaults are now availability 0.5 / latency 0.25 / throughput 0.25. Console buttons follow the five values and the metrics table gains a `token/s` column.
- **指标表状态列拆分**：原「状态」列把指标新鲜度与健康状态合成一格（陈旧会盖住健康态），现拆为「指标状态」（新鲜 / 陈旧 / 无样本）与「健康」（正常 / 冷却中 / 已退役）两列。
  **Metrics table status column split**: the former single status cell mixed metric freshness with health (a stale metric hid an unhealthy provider). It is now two columns — metrics state (fresh / stale / no samples) and health (healthy / cooling down / retired).
- **许可证改为 Apache-2.0**：由 AGPL-3.0-only 改为 Apache-2.0（宽松许可、含明确专利授权；不再有「把修改版作为网络服务提供须开源」的义务）。新增仓库根 `NOTICE`，deb / rpm 包与 Windows 便携版说明同步更新；`Cargo.toml` 的 `license` 字段改为 `Apache-2.0`。
  **License changed to Apache-2.0**: from AGPL-3.0-only to Apache-2.0 (permissive, with an explicit patent grant; the obligation to open-source modified versions offered as a network service is gone). A repo-root `NOTICE` was added, deb/rpm packages and the Windows portable readme were updated accordingly, and `Cargo.toml`'s `license` field is now `Apache-2.0`.

### Fixed

- **高优先级 Provider 被会话粘性永久晾置**：粘性命中的凭据此前无条件置顶，导致高档位首次失败后会话被固定在低档位（TTL 24 小时且跨重启恢复），高档位再不被尝试。现会话记录只在当前候选最高档位内生效，跨档位命中被忽略（条目保留），高档位恢复后自动重新优先。
  **High-tier providers starved by session stickiness**: a stickiness hit used to be pinned unconditionally, so after the first failure in a high tier the session stayed on the lower tier (24h TTL, restored across restarts) and the high tier was never tried again. Session records now only apply within the highest tier among the current candidates; cross-tier hits are ignored (the entry is kept) and the high tier returns to priority as soon as it recovers.
- **`round_robin` 不再使用会话记录**：默认策略的行为回到「纯档位 + 档内轮询」。
  **`round_robin` no longer uses session records**: the default strategy is back to "tier priority + in-tier round-robin".
- **图表 Y 轴刻度被裁切 / 字号偏大**：用量趋势图的 Y 轴原先用负的 `margin.left` 抵消内边距、并给轴固定偏窄的宽度，三位数以上（如 `3.68M`、`1.0K`）被容器裁掉首字符；现去掉负留白、轴宽改为按刻度实测（`width="auto"`），刻度字号统一为 11px。
  **Usage chart Y-axis ticks clipped / font too large**: the axis used a negative `margin.left` to cancel padding plus a fixed narrow width, so three-digit values (e.g. `3.68M`, `1.0K`) lost their first character. The negative margin is gone, the axis width is measured from the ticks (`width="auto"`), and the tick font is unified at 11px.
- **客户端 deb 版本号未改成 `~`**：Tauri bundler 把 `0.5.0-rc.2` 原样写进 deb 的 `Version`，dpkg 会拆成上游 `0.5.0` + revision `rc.2`，排序反而高于正式版（apt 拒绝降级）。现由 `scripts/package-linux-app.sh` 在重写包名时一并把 `-` 改成 `~`（`0.5.0~rc.2`）并校验；服务包的 deb / rpm 也改为由 `scripts/package-linux.sh` 显式映射（不再依赖 `cargo-deb` 的隐式转换）。
  **Client deb version not written with `~`**: the Tauri bundler wrote `0.5.0-rc.2` verbatim into the deb `Version`, which dpkg splits into upstream `0.5.0` + revision `rc.2`, sorting *above* the stable release (apt then refuses the downgrade). `scripts/package-linux-app.sh` now rewrites `-` to `~` (`0.5.0~rc.2`) while renaming the package and verifies the result; the service package's deb/rpm are likewise mapped explicitly by `scripts/package-linux.sh` instead of relying on cargo-deb's implicit conversion.

### Removed

- **`uptime`（可用性优先）选号策略已删除**：语义并入 `auto`（`w_uptime` 默认 0.5）。存量路由由迁移 `0002_selection_strategy_redesign.sql` 改写为 `auto`；写入接口对 `uptime` 返回 422 并提示改用 `auto`。
  **`uptime` selection strategy removed**: its semantics merged into `auto` (`w_uptime` defaults to 0.5). Existing routes are rewritten to `auto` by migration `0002_selection_strategy_redesign.sql`; the write API returns 422 for `uptime` and suggests `auto`.

## [0.5.0-rc.2] - 2026-10-30

### Changed

- **产物命名带操作系统标记**：`solidway[-app]_<ver>_<os>_<arch>[.<ext>]`（`<os>` = `linux` / `windows` / `macos`），服务包为 `solidway_<ver>-<rev>_<os>_<arch>`，例如 `solidway_0.5.0~rc.2-1_linux_amd64.deb`、`solidway-app_0.5.0-rc.2_macos_arm64.dmg`、`solidway-app_0.5.0-rc.2_windows_x64_portable.zip`，便于在 Release 资产列表里辨认平台。
  **Artifact names carry an OS marker**: `solidway[-app]_<ver>_<os>_<arch>[.<ext>]` (`<os>` = `linux` / `windows` / `macos`), service packages `solidway_<ver>-<rev>_<os>_<arch>`, e.g. `solidway_0.5.0~rc.2-1_linux_amd64.deb`, `solidway-app_0.5.0-rc.2_macos_arm64.dmg`, `solidway-app_0.5.0-rc.2_windows_x64_portable.zip`, so platforms are recognizable in the Release asset list.
- **固定构建机**：发布与 CI 的 Ubuntu job 改为 `ubuntu-22.04`（glibc 2.35，比 24.04 的 2.39 兼容更老的发行版）、Windows job 改为 `windows-2022`、macOS arm64（发布 + CI）改为 `macos-15`（`macos-14` 镜像已 deprecated）、Intel leg 保持 `macos-15-intel`；三平台均不再使用 `-latest`，避免基础镜像迁移被动抬高依赖下限或改变工具链。
  **Pinned build runners**: release and CI Ubuntu jobs now use `ubuntu-22.04` (glibc 2.35, compatible with older distros than 24.04's 2.39), Windows jobs `windows-2022`, macOS arm64 (release + CI) `macos-15` (the `macos-14` image is deprecated), and the Intel leg stays on `macos-15-intel`. No platform uses `-latest` anymore, so a base-image migration cannot silently raise the dependency floor or change the toolchain.

### Fixed

- **Linux 22.04 构建失败**：`rust-cache` 默认只按 `runner.os` 分桶，把 24.04（glibc 2.39）上编译的 `aws-lc-sys` 目标文件复用到 22.04（glibc 2.35）上，链接时报 `undefined symbol: __isoc23_sscanf` / `__isoc23_strtol`；现所有缓存步骤的 `key` 带上 runner 镜像标签（`ubuntu-22.04` / `macos-15` / `macos-15-intel` / `windows-2022`）。
  **Linux 22.04 build failure**: `rust-cache` bucketed only by `runner.os`, reusing `aws-lc-sys` objects built on 24.04 (glibc 2.39) on 22.04 (glibc 2.35), which failed at link time with `undefined symbol: __isoc23_sscanf` / `__isoc23_strtol`. Every cache step now keys on the runner image label (`ubuntu-22.04` / `macos-15` / `macos-15-intel` / `windows-2022`).
- **发布资产**：Windows 便携版的 `solidway.exe` / `SolidwayApp.exe` 不再作为独立 Release 资产上传（发布物只有便携 zip，避免重复下载与体积误解）；发布收集步骤跳过 `*/portable/*`。
  **Release assets**: the Windows portable `solidway.exe` / `SolidwayApp.exe` are no longer uploaded as standalone Release assets (the portable zip is the only artifact, avoiding duplicate downloads and size confusion); the collection step skips `*/portable/*`.

## [0.5.0-rc.1] - 2026-10-30

首个公开预发布版本。
First public pre-release.

### Added

- **数据面 / 控制面单进程**：一个静态二进制内含转发引擎、管理 API 与内嵌控制台，运行期不联系任何外部控制面。
  **Single process for data plane and control plane**: one static binary ships the forwarding engine, the admin API and the embedded console, and contacts no external control plane at runtime.
- **保真转发**：三种入站协议族（OpenAI Chat Completions、OpenAI Responses、Anthropic Messages）各按自身语义转发；请求体、响应体与流式帧按原始分块边界透传，唯一改写点是别名生效时的顶层 `model`，不做跨协议翻译、不改写提示词。
  **Faithful forwarding**: three inbound protocol families (OpenAI Chat Completions, OpenAI Responses, Anthropic Messages) are forwarded with their own semantics; request bodies, response bodies and stream frames pass through with their original chunk boundaries. The only rewrite is the top-level `model` when an alias applies — no cross-protocol translation and no prompt rewriting.
- **池化凭据与选号**：路由即凭据池；支持 `round_robin` / `latency` / `uptime` / `auto` 策略与档位优先、会话粘性；首字节前故障静默换号。
  **Pooled credentials and selection**: a route is a credential pool; supports `round_robin` / `latency` / `uptime` / `auto` strategies with tier priority and session stickiness, and switches credentials silently on pre-first-byte failures.
- **健康与失败分类**：`401` 退役、限流 / 额度 / 权限类进入定时冷却、请求本身错误不摘除；探测自动恢复；事件（incidents）与 webhook 告警带重试与按凭据节流。
  **Health and failure classification**: `401` retires a credential, rate-limit / quota / permission errors enter a timed cooldown, and request-level errors do not evict; probes recover credentials automatically; incidents and webhook alerts retry and are throttled per credential.
- **控制台（中 / 英）**：路由、Provider 凭据（加密存储 + 掩码展示 + 模型发现）、API Key、按路由与全局用量、事件、用户、系统设置、内置 TLS（ACME `http-01` / `tls-alpn-01`）。
  **Console (zh / en)**: routes, provider credentials (encrypted at rest, masked display, model discovery), API keys, per-route and global usage, incidents, users, system settings, and built-in TLS (ACME `http-01` / `tls-alpn-01`).
- **用量归属**：小时 / 天聚合桶（请求、错误、换号、TTFB、延迟直方图、token、字节），可按路由、API Key、Provider、模型、owner 维度归因；逐条明细可选保留并按比例采样。
  **Usage attribution**: hourly / daily aggregate buckets (requests, errors, switches, TTFB, latency histogram, tokens, bytes), attributable by route, API key, provider, model and owner; per-request detail retention is optional and ratio-sampled.
- **Provider 目录**：基于 models.dev 生成的预设，含 Vertex / Azure / Bedrock（SigV4）端点模板。
  **Provider catalog**: models.dev-generated presets, including Vertex / Azure / Bedrock (SigV4) endpoint templates.
- **桌面客户端**：Linux（deb / AppImage）、macOS（dmg，Developer ID 签名 + 公证）、Windows（NSIS / MSI + 便携 zip），内置网关与托盘。
  **Desktop clients**: Linux (deb / AppImage), macOS (dmg, Developer ID signed + notarized) and Windows (NSIS / MSI + portable zip), each bundling the gateway and a tray icon.
- **发布流水线**：`v*` 标签触发，校验版本与 CHANGELOG 条目后构建并挂载全部产物。
  **Release pipeline**: triggered by `v*` tags; validates the version and the CHANGELOG entry, then builds and attaches all artifacts.

### Fixed

- **token 统计恒为 0**：上游按 `accept-encoding` 压缩响应时，网关此前把压缩字节直接当 JSON / SSE 解析，导致 usage 永远缺失。现按 `content-encoding`（`gzip` / `deflate` / `br` / `zstd`）**旁路解码后再解析**，转发字节与响应头保持原样。
  **Token usage always 0**: when the upstream compressed the response per `accept-encoding`, the gateway parsed the compressed bytes as JSON / SSE, so usage was always missing. It is now decoded on a side channel per `content-encoding` (`gzip` / `deflate` / `br` / `zstd`) before parsing, while forwarded bytes and headers stay untouched.
- **流式用量缺失**：OpenAI Chat Completions 流式请求未声明 `stream_options` 时，由数据面补 `include_usage`（已声明取值、非流式与其他协议族不注入），否则上游不回传 usage。
  **Missing streaming usage**: for OpenAI Chat Completions streaming requests without `stream_options`, the data plane injects `include_usage` (only when the field is absent, never for non-streaming or other protocol families); otherwise the upstream omits usage.
- **Provider 凭据掩码**：由「仅末 4 位」改为「首尾各 4 位」，并在读取时按当前规则从密文重算，存量记录无需重新保存；编辑弹窗以 placeholder 直接显示当前掩码。
  **Provider credential masking**: from "last 4 characters only" to "first 4 and last 4", recomputed from the ciphertext on read with the current rule, so existing records need no re-save; the edit dialog shows the mask directly as a placeholder.
- **模型清单**：默认只显示一个模型 id，需要对外改名时才展开「上游 id / 对外名称」两列；重新获取模型按上游 id 合并去重并恢复上游列表顺序，改名行不再重复插入。
  **Model list**: a single model id is shown by default, and the "upstream id / public name" columns only expand when renaming; refetching merges and dedupes by upstream id, restores the upstream order, and no longer duplicates renamed rows.
- **打包**：`v*` 发布时 RPM 构建因 semver 预发布 `-`（RPM `Version` 不允许）失败，现将 `-` 映射为 `~`（`0.5.0-rc.1` → `0.5.0~rc.1`），deb / rpm 排序均低于同号正式版。
  **Packaging**: RPM builds failed on `v*` releases because of the semver pre-release `-` (illegal in RPM `Version`); `-` is now mapped to `~` (`0.5.0-rc.1` → `0.5.0~rc.1`), so deb / rpm sort below the corresponding stable release.
- **Windows MSI**：WiX 的 `ProductVersion` 只接受数字，非数字预发布标识符（`rc.1`）会让 msi 打包失败；现由 `scripts/package-windows.sh` 把预发布里的数字映射到 build 段（`0.5.0-rc.1` → `0.5.0.1`），产物文件名仍为 `0.5.0-rc.1`。
  **Windows MSI**: WiX's `ProductVersion` only accepts digits, so a non-numeric pre-release identifier (`rc.1`) broke msi packaging; `scripts/package-windows.sh` now maps the pre-release number into the build segment (`0.5.0-rc.1` → `0.5.0.1`), while artifact names stay `0.5.0-rc.1`.
- **macOS 分发**：dmg 安装盘布局（Applications 链接与图标定位）、Developer ID 签名 + Apple 公证双钉票、Gatekeeper 验收。
  **macOS distribution**: dmg disk-image layout (Applications link and icon placement), Developer ID signing plus Apple notarization with both staples, and Gatekeeper validation.

[Unreleased]: https://github.com/zeaphoo/solidway/compare/v0.6.0...HEAD
[0.6.0]: https://github.com/zeaphoo/solidway/releases/tag/v0.6.0
[0.5.0-rc.3]: https://github.com/zeaphoo/solidway/releases/tag/v0.5.0-rc.3
[0.5.0-rc.2]: https://github.com/zeaphoo/solidway/releases/tag/v0.5.0-rc.2
[0.5.0-rc.1]: https://github.com/zeaphoo/solidway/releases/tag/v0.5.0-rc.1
