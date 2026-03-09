# ClaWallet

Ethereum HD Wallet App (iOS & Android)

## Architecture

- **UI Layer**: Flutter (Dart)
- **Crypto Core**: Rust (via `flutter_rust_bridge` v2 / FFI)
- **Secure Storage**: iOS Keychain / Android Keystore
- **Detailed architecture**: TBD

## File Structure (Planned)

```
ClaWallet/
  lib/                  # Flutter/Dart code
  rust/                 # Rust crypto core
  ios/                  # iOS native config
  android/              # Android native config
  test/                 # Dart tests
  rust/tests/           # Rust tests
  docs/
    prd/              # 产品需求文档
    architecture/     # 架构设计文档
    design/           # UI 规格文档
    test/             # 测试方案与验收报告
    plans/            # 实现计划
  designs/              # .pen 设计稿文件
  .claude/rules/        # 开发规范（自动加载）
  .claude/skills/       # 项目 skills
```

## Rules

开发规范位于 `.claude/rules/`，自动加载：

- `rust.md` — Rust 编码、错误处理、内存安全、依赖管理
- `flutter.md` — Flutter/Dart 架构、编码风格、Widget、路由、性能
- `ffi-bridge.md` — Flutter ↔ Rust FFI 桥接、数据传输、异步、安全约束
- `security.md` — 钱包安全红线、密钥管理、安全编码、构建安全
- `testing.md` — 分层测试策略、Rust/FFI/Flutter 测试、安全测试、CI/CD 流水线
- `workflow.md` — 开发流程、Git 规范

## 角色与工作流

项目定义了 4 个协作角色，作为 `.claude/skills/` 中的 skill，在开发流程中按瀑布式串联执行。

### 角色清单

| 角色 | Skill | 触发时机 |
|------|-------|---------|
| 产品经理 | `product-manager` | 新功能/需求讨论时 |
| 架构师 | `architect` | PRD 确认后，进行技术方案设计时 |
| UIUX 设计师 | `uiux-designer` | 架构确认后，进行界面设计时 |
| 测试工程师 | `test-engineer` | 架构确认后，制定测试方案时 |

### 瀑布式开发流程

新功能开发必须按以下阶段顺序执行，每个阶段须经用户确认后进入下一阶段：

1. **需求阶段** — 调用 `product-manager` skill
   - 输入：用户的功能想法/需求描述
   - 输出：PRD 文档（`docs/prd/`）
   - 门禁：用户确认 PRD

2. **架构阶段** — 调用 `architect` skill
   - 输入：已确认的 PRD
   - 输出：架构设计文档（`docs/architecture/`）
   - 门禁：用户确认架构方案

3. **设计阶段** — 调用 `uiux-designer` skill
   - 输入：已确认的 PRD + 架构文档
   - 输出：UI 规格文档（`docs/design/`）+ .pen 设计稿（`designs/`）
   - 门禁：用户确认规格文档 → 确认设计稿

4. **测试方案阶段** — 调用 `test-engineer` skill
   - 输入：已确认的 PRD + 架构文档
   - 输出：测试方案（`docs/test/`）
   - 门禁：用户确认测试方案

5. **实现阶段** — 使用现有 skills（`writing-plans` → `subagent-driven-development` / `executing-plans`）
   - 输入：架构文档 + UI 规格 + 测试方案
   - 遵循 TDD 流程（`test-driven-development` skill）

6. **验收阶段** — 再次调用 `test-engineer` skill（验收模式）
   - 输入：实现代码 + 测试方案
   - 输出：验收报告（`docs/test/`）
   - 门禁：验收报告通过

### 协作原则

- **阶段门禁不可跳过**：每个阶段产出必须经用户明确确认后才进入下一阶段
- **上游文档为输入**：每个角色必须引用上游已确认的文档作为工作依据
- **安全优先**：所有角色的产出必须符合 `security.md` 中的红线约束
- **文档即契约**：角色间的交接以文档为准，不依赖口头/隐含约定
- **可独立调用**：虽有瀑布流程，但各角色也可独立调用（如只做架构评审、只做测试方案）

## Notes

- Detailed technical architecture, crate selection, and state management decisions to be added after design discussion.
