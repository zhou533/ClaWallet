# 安全规范

## CRITICAL — 钱包安全红线

以下规则无例外，违反任何一条即阻断 PR：

- **私钥和助记词 MUST NEVER**：
  - 出现在日志、调试输出、错误消息、分析埋点中
  - 以明文存储在任何位置（内存长期持有、磁盘、SharedPreferences、UserDefaults）
  - 以明文跨越 FFI 边界
  - 以任何形式提交到版本控制（测试用例使用公开测试向量）
  - 通过网络传输（即使加密通道）

## 密钥管理

- 所有密钥派生、签名、种子操作 **只在 Rust 层执行**
- Rust 内存中的密钥必须使用 `zeroize` crate，实现 `ZeroizeOnDrop`
- 使用 `secrecy::Secret<T>` 包装，防止意外 Debug/Display/Serialize
- iOS：Keychain 使用 `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
- Android：Keystore 使用 `setUserAuthenticationRequired(true)`（如设备支持）
- 永远不向 Dart 层导出原始密钥——只传递签名后的交易或公开数据

## 安全编码

- 生产构建中敏感流程禁止 `print()` / `debugPrint()` / `log()`
- 密钥相关的相等性比较使用常量时间比较（`subtle::ConstantTimeEq`）
- 禁止动态代码加载或 eval 类模式
- 所有外部网络请求必须使用 TLS，启用证书验证
- 用户输入（地址、金额）在处理前必须做格式和范围校验
- 交易签名前必须向用户展示完整的交易详情并获得确认

## 依赖安全

- 密码学 crate：仅使用经审计的库（`k256`, `tiny-bip39`, `coins-bip32`, `sha2`, `hmac`, `aes-gcm`）
- 安全敏感路径上最小化第三方依赖
- 添加依赖前必须审查：维护状态、已知漏洞、许可证兼容性
- `Cargo.lock` 和 `pubspec.lock` 必须提交到版本控制
- 定期运行 `cargo audit` 和 `flutter pub audit`
- 使用 `cargo deny` 检查供应链风险

## 构建安全

- Release 构建启用代码混淆（Flutter `--obfuscate --split-debug-info`）
- 禁止在 release 构建中包含调试符号或详细错误信息
- iOS 启用 App Transport Security (ATS)
- Android `minSdkVersion` 不低于 23（Keystore 兼容性）
