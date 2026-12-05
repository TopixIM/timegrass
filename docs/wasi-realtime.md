# Timegrass WASI Realtime 架构与验证说明

`timegrass` 在保留既有 `:default`（浏览器客户端）与 `:server`（原生服务端）入口的同时，新增 `:wasi-server` 与 `:wasi-host` 入口：通过 `calcit wasi --world realtime` 直接编译出 `calcit:realtime@0.1.0` WASM Component（输出至 gitignore 忽略的 `.calcit/wasi-out/program.wasm`），并由 `calcit-wss` 提供的 `wss.wasi/wss-serve-realtime-component!` 驱动 WebSocket、HTTP `/health` 与 `storage.cirru` 原子持久化。业务仓库中不包含任何 `.rs`、`Cargo.toml`、`.wit` 或预编译 `.wasm` 文件。

## 架构与协议对齐

1. **生态共享闭合能力**（`calcit 0.60.0`、`calcit.std 0.2.72`、`calcit-wss 0.3.0`、`recollect 0.3.22`、`cumulo-reel.calcit 0.3.19`）
   - `calcit.std.cirru-edn`：纯 Static Core Cirru EDN 索引解析与格式化，处理单行实时消息及持久化 `storage.cirru`。
   - `calcit.std.pure`：`md5` 与 `hex-color-from-seed`，兼容 Native / JS / WASM。
   - `cumulo-reel.core` & `cumulo-reel.realtime`：`TypedReelState`、`reel-reducer-pure`、`CredentialsPair`、`MessageRecord`、`twig-messages-map`。
   - `recollect.edn-diff`：`TwigVal`、`diff-twig-val`、`fmt-twig-val`、`fmt-change-list`，生成与前端 `recollect.schema` / `app.client/validate-server-patch` 对齐的增量变更。
   - `wss.realtime` & `wss.wasi`：定义实时边界 `OutboundFrame`、`StepResult`、`EngineError` 与 Wasmtime 原生组件宿主。
2. **`app.wasi-model`**
   - 闭合建模 `TimegrassDb`、`TimegrassUser`、`UserTasks`、`TaskRecord`、`NoteRecord`、`TimegrassRoute`、`TimegrassSession`、`ClientMsg`、`WireOp`、`ApplyOutcome`。
   - 使用纯 Gregorian UTC 时间解析与日历算术（`parse-iso-ms`、`ms->year-month`）驱动 `:history`（`twig-tasks-by-week`）与 `:notes`（`twig-notes-by-month`）投影，避免引入额外时钟/日期宿主依赖。
3. **`app.wasi-server`**
   - 导出 5 个同步实时组件接口：`init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot`。
   - 保留 `Timegrass` 同步协议（`:sync/active`、`:sync/heartbeat` -> `:effect/pong`、`:sync/idle`、`:sync/resume`、`:sync/ack`、`:dispatch`），输出 `:: :snapshot <rev> <view>` 与 `:: :patch <base-rev> <rev> $ [] ...`。
4. **`app.wasi-host`**
   - 通过 `wss.wasi/wss-serve-realtime-component!` 启动宿主，支持 `TIMEGRASS_COMPONENT`、`TIMEGRASS_STORAGE`、`HOST` 与 `PORT`（默认 `11009`）及 Ctrl-C 退出。

## 构建与验证命令

```bash
calcit calcit.cirru --entry wasi-server --check-only
calcit calcit.cirru --entry wasi-host --check-only
calcit calcit.cirru --entry wasi-server test app.wasi-model --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-server --require-match
yarn build-wasi
node scripts/check-wasi-realtime.mjs
# 本地启动 WASI 实时服务
yarn run-wasi-server
```

## 限制

- `node scripts/check-wasi-realtime.mjs` 需 Node.js 24（或 Node.js 20 加 `--experimental-websocket`），且本地构建 `calcit-wss` 原生宿主扩展需匹配 Rust `1.100.0` 工具链。
- 为兼容现有 `storage.cirru` 存档与原生 `:server` 入口，`app.wasi-model` 沿用原有普通 `{}` Cirru EDN 字段约定读写用户、任务与笔记记录。
