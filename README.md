# Timegrass

Time flies and tasks grow like grass.

- 源码浏览：<a href="https://repo.calcit-lang.org/calcit-viewer/?repo=TopixIM/timegrass" target="_blank" rel="noopener noreferrer">Calcit Viewer</a>

## 架构概览

Timegrass 使用 Calcit 0.80.6 WASI HTTP Component + Unionid 数据库 + Respo / Vite COS CDN 架构：

- **后端 (`--entry http`)**：纯 API WASI HTTP Component（`app.wasi.http/handle-request`），通过 `unionid.calcit` 读写 `users`、`tasks`、`notes` 三张表。认证采用 Argon2id 密码哈希、AEAD 加密 HttpOnly Cookie（`timegrass_session`）与 HS256 JWT，并通过 `APP_INVITE_CODE` 控制注册准入与严格的用户数据隔离。
- **前端 (`--entry web`)**：基于 Respo 与 `js-ffi.ajax` 构建的响应式单页应用，包含「进行中」「历史（分页搜索）」「笔记」「账号」四个视图；静态资源经 Vite 构建上传至 COS CDN，`index.html` 与 `build/program.wasm` 部署至生产主机。
- **数据库 Schema**：定义于 `db/schema.unid`、`db/migrations/0001_initial.unid` 与 `db/queries/*.unid`。

## 本地开发与验证

```bash
corepack enable
corepack prepare yarn@4.18.0 --activate

# 依赖与锁定校验
caps --strict --ci --locked
yarn install --immutable

# 格式化与全量类型检查
calcit calcit.cirru edit format
calcit calcit.cirru --entry http --check-only --all-defs --include-tests
calcit calcit.cirru --entry web --check-only --all-defs --include-tests

# 后端配置与路由/隔离测试
calcit calcit.cirru --entry http test app.wasi.config --require-match
calcit calcit.cirru --entry http test app.wasi.http --require-match

# 构建 WASI HTTP Component 与前端产物
yarn build-wasi
VITE_BASE_URL=https://cos-sh.tiye.me/TopixIM/timegrass/ yarn compile-page
VITE_BASE_URL=https://cos-sh.tiye.me/TopixIM/timegrass/ yarn release-page
```

## License

MIT
