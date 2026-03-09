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

## Notes

- Detailed technical architecture, crate selection, and state management decisions to be added after design discussion.
