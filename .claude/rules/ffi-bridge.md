# FFI 桥接规范 (Flutter ↔ Rust via flutter_rust_bridge v2)

## 基本原则

- FFI 是安全边界：Rust 侧必须验证所有来自 Dart 的输入，不信任任何跨桥数据
- 最小暴露原则：只暴露 Dart 层真正需要的函数，内部实现保持 `pub(crate)`
- 单向敏感数据流：私钥/种子/助记词永远不跨越 FFI 到 Dart 层

## 数据传输

- 跨 FFI 传递的结构体使用 `flutter_rust_bridge` 的自动序列化
- 大型二进制数据（签名后的交易）使用 `Vec<u8>` / `Uint8List`
- 枚举错误码 + 错误消息字符串作为错误返回格式
- 禁止跨 FFI 传递裸指针，除非 flutter_rust_bridge 内部需要

## 错误处理

- Rust 侧 FFI 函数禁止 panic——所有错误必须转为 `Result`
- 使用统一的 `FfiError` 枚举，包含错误码和消息
- Dart 侧对 FFI 调用统一 try-catch，转换为应用层错误类型
- 错误消息中禁止包含敏感信息（密钥片段、助记词等）

## 异步与线程

- 耗时操作（签名、密钥派生）在 Rust 侧使用 `flutter_rust_bridge` 的异步支持
- 不要在 Dart UI 线程同步调用耗时 FFI 函数
- Rust 侧使用 `tokio` 或 `flutter_rust_bridge` 提供的线程池

## 安全约束

- 敏感数据如需跨桥，必须先在 Rust 侧加密，Dart 侧只持有密文
- 返回给 Dart 的数据仅限：公钥、地址、签名后的交易、余额、交易历史
- FFI 函数入参的地址、金额等须在 Rust 侧做格式和范围校验

## 命名与组织

- Rust FFI 模块统一放在 `rust/src/api/` 目录
- FFI 函数命名：`snake_case`，前缀表明领域（`wallet_create`, `tx_sign` 等）
- Dart 生成代码放在 `lib/src/bridge/` 目录，不手动修改生成的文件
- 手写的 Dart wrapper 放在 `lib/src/services/`，封装 FFI 调用并添加类型安全

