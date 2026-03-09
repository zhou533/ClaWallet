# Rust 开发规范

## 格式化与静态分析

- 所有代码必须通过 `cargo fmt` (rustfmt) 格式化
- 所有代码必须通过 `cargo clippy -- -D warnings`，零警告
- CI 中同时运行 `cargo fmt --check` 和 `clippy`

## 安全与正确性

- 禁止使用 `unsafe`，除非有书面理由并经过 code review
- 如必须使用 `unsafe`，须在同一 PR 中附带 `// SAFETY:` 注释说明不变量
- 启用 `#![deny(unsafe_code)]`，需要例外时使用 `#[allow(unsafe_code)]` 逐函数豁免
- 所有 `unwrap()` / `expect()` 仅允许在测试代码和可证明不会 panic 的场景中使用
- 生产代码中优先使用 `?` 操作符传播错误，返回 `Result<T, E>`

## 错误处理

- 定义模块级错误枚举，使用 `thiserror` 派生 `Error` trait
- 对外暴露的 API 使用 `Result<T, ClaWalletError>`，不要泄露内部错误类型
- FFI 边界错误用错误码 + 错误消息字符串返回，不要 panic 跨越 FFI

## 内存与密码学安全

- 所有敏感数据（私钥、助记词、种子）类型必须实现 `Zeroize` + `ZeroizeOnDrop`
- 使用 `secrecy::Secret<T>` 包装敏感值，防止意外打印/序列化
- 禁止对敏感数据实现 `Debug`、`Display`、`Serialize`
- 使用 `subtle::ConstantTimeEq` 进行密钥相关的相等性比较

## 依赖管理

- 密码学 crate 优先选用经审计的库：`k256`, `tiny-bip39`, `coins-bip32`, `sha2`, `hmac`, `aes-gcm`, `rand`
- 添加新依赖前必须检查：维护状态、安全审计历史、最小化传递依赖
- `Cargo.lock` 必须提交到版本控制
- 定期运行 `cargo audit` 检查已知漏洞
- 使用 `cargo deny` 检查许可证合规性

## 项目结构

- 一个 crate 一个职责：`core`（密码学）、`ffi`（桥接层）分离
- 公共 API 最小化：默认 `pub(crate)`，只有 FFI 需要的才 `pub`
- 模块文件使用 `mod.rs` 或同名文件夹均可，但项目内保持一致

## 文档

- 所有 `pub` 函数和类型必须有 `///` doc 注释
- 在 `lib.rs` 顶部启用 `#![warn(missing_docs)]`
- 复杂算法附带参考链接（BIP 编号、EIP 编号等）
