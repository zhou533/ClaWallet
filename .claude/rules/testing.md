# 测试规范

## 总则

- 禁止在测试中使用真实私钥——仅使用公开测试向量或确定性测试种子
- 测试分层：Rust 单元 → Rust 集成 → FFI 桥接 → Flutter 单元/Widget → Flutter 集成
- 每层独立可运行，不依赖上层

---

## Rust 测试

### 运行器

- 使用 `cargo-nextest` 替代 `cargo test`（进程隔离、最高 3x 提速、自动 flaky 检测）
- CI 中使用 `cargo nextest run --all-features`

### 单元测试

- 使用 `#[cfg(test)]` 内联模块组织，放在被测代码旁
- 密码学函数必须有已知测试向量测试（BIP-32, BIP-39, EIP-155, EIP-191, EIP-712 等）
- 使用 `test-case` crate 做参数化测试向量验证
- Mock 仅限外部边界（RNG、网络、存储、时间），使用 `mockall` crate
- 密码学原语永远不 mock——必须用真实实现 + 测试向量验证

### 集成测试

- 放在 `tests/` 目录，每个文件编译为独立 crate，只测公共 API
- 覆盖跨模块流程：mnemonic → seed → master key → derived key → address → sign

### 属性测试

- 使用 `proptest`（优于 `quickcheck`：策略组合更灵活、shrinking 感知约束、不生成无效输入）
- 必须覆盖：序列化/反序列化往返、密钥派生后仍为有效 secp256k1 点、助记词 roundtrip

### Fuzz 测试

- 使用 `cargo-fuzz`（libFuzzer）对安全关键输入做模糊测试
- 必须 fuzz 的目标：mnemonic 解析、密钥派生、交易签名、地址解码、RLP 解码
- 使用 `arbitrary` crate 做结构化 fuzzing
- fuzz corpus (`fuzz/corpus/`) 提交到版本控制
- CI 中每个目标限时 5 分钟：`cargo +nightly fuzz run <target> -- -max_total_time=300`
- 任何 fuzz 目标在任意输入下都不应 panic

### Benchmark

- 使用 `criterion` v0.5+ 做统计驱动的性能基准测试
- 覆盖密钥派生、签名、地址生成等核心操作
- CI 中运行 benchmark 并检测性能回退

### 覆盖率

- 使用 `cargo-llvm-cov` 生成 LCOV 格式覆盖率报告

### 目录结构

```
rust/
  src/
    mnemonic.rs          # 内联 #[cfg(test)] 单元测试
    key_derivation.rs    # 内联 #[cfg(test)] 单元测试
    signing.rs           # 内联 #[cfg(test)] 单元测试
  tests/
    bip32_vectors.rs     # BIP-32 官方测试向量
    bip39_vectors.rs     # BIP-39 官方测试向量
    wycheproof.rs        # Wycheproof ECDSA 向量
    full_derivation.rs   # 全链路集成测试
  benches/
    crypto_bench.rs      # Criterion 基准测试
  fuzz/
    fuzz_targets/        # Fuzz 目标
    corpus/              # Fuzz 语料库（提交到 VCS）
  test_data/
    bip39_vectors.json   # 测试向量数据文件
```

---

## FFI 桥接测试

### 分层策略（flutter_rust_bridge v2 推荐）

1. **Rust 逻辑独立测试**：`cargo nextest run`，不涉及桥接层
2. **Dart 逻辑独立测试**：mock `RustLibApi` 类，通过 `RustLib.init(api: mockApi)` 注入
3. **桥接集成测试**：`flutter test integration_test/`，编译真实 Rust 代码，不 mock

### Dart 侧 Mock FFI

- flutter_rust_bridge v2 生成 `RustLibApi` 抽象类——mock 的关键接入点
- 使用 `mocktail` 创建 `MockRustLibApi extends Mock implements RustLibApi`
- 在 `setUp` 中调用 `RustLib.init(api: mockApi)` 注入
- 所有 Widget 和 unit 测试通过此方式隔离 Rust 依赖

### 错误传播测试

- Rust `Result::Err` 自动转为 Dart `AnyhowException`——须测试错误消息正确传递
- 测试所有错误枚举变体在 Dart 侧可正确捕获和区分
- 错误消息中禁止包含敏感信息——测试须验证此约束

### 异步 FFI 测试

- flutter_rust_bridge v2 支持 Rust `async fn`——测试异步操作的完成和超时
- 耗时操作的测试须验证不阻塞 Dart UI 线程
- 集成测试中验证真实 Rust 异步操作的端到端完成

### 端到端链路测试

- 至少覆盖：mnemonic 生成 → 钱包创建 → 地址验证 → 交易签名 → 签名恢复
- 使用已知测试向量验证：测试助记词 → 预期地址
- 集成测试中不 mock——使用真实编译的 Rust .so/.dylib

---

## Flutter 测试

### Mock 框架

- 使用 `mocktail`（优于 `mockito`：无需 codegen、原生 null safety、更少样板代码）
- Mock FFI 层：通过 mock `RustLibApi`，使用 `RustLib.init(api: mockApi)` 注入

### Widget 测试

- 覆盖所有关键用户流程（创建钱包、发送、接收、备份助记词）
- 测试文件与源文件同名，后缀 `_test.dart`
- 所有 Widget 测试通过 mock `RustLibApi` 隔离 Rust 依赖

### 状态管理测试

- Riverpod：使用 `ProviderContainer` 隔离测试，每个测试独立 container，`tearDown` 中 `dispose`
- BLoC：使用 `bloc_test` 的 `blocTest` 验证状态流转
- 测试 loading / success / error 全部状态路径

### Golden 测试

- 使用 `alchemist`（已取代停止维护的 `golden_toolkit`）
- golden 文件存放在 `test/goldens/`，提交到版本控制
- 在单一平台（CI 中使用 Linux）生成，避免跨平台字体渲染差异
- 更新命令：`flutter test --update-goldens`
- 不提交 `failures/` 目录

### 集成测试

- 使用 `integration_test` 包覆盖端到端场景
- 集成测试中不 mock `RustLibApi`——使用真实编译的 Rust 库
- 运行命令：`flutter test integration_test/`

### 覆盖率

- 使用 `flutter test --coverage` 生成 LCOV 格式覆盖率

---

## 安全测试

### 测试向量来源

| 标准 | 来源 |
|------|------|
| BIP-39 助记词 | [Trezor vectors.json](https://github.com/trezor/python-mnemonic/blob/master/vectors.json)（密码为 `"TREZOR"`） |
| BIP-32 HD 密钥 | [BIP-32 规范](https://github.com/bitcoin/bips/blob/master/bip-0032.mediawiki)（Test Vectors 1-5） |
| ECDSA (secp256k1) | [Google Wycheproof](https://github.com/google/wycheproof) |
| EIP-155 交易签名 | [EIP-155 规范](https://eips.ethereum.org/EIPS/eip-155) |
| EIP-191 personal_sign | [EIP-191 规范](https://eips.ethereum.org/EIPS/eip-191) |
| EIP-712 typed data | [EIP-712 规范](https://eips.ethereum.org/EIPS/eip-712) |
| Keccak-256 | NIST SHA-3 测试向量 |

### Zeroize 测试

- 所有敏感类型必须 derive `Zeroize` + `ZeroizeOnDrop`
- 使用 `secrecy::Secret<T>` 包装，防止意外打印/序列化
- 注意 Rust move 语义可能在旧栈位置留下副本——`String`/`Vec` 扩容也会留下旧副本
- CI 中可通过检查生成的汇编验证 `write_volatile` 存在于 drop 实现中

### Timing Side-Channel 测试

- 使用 `subtle::ConstantTimeEq` 做密钥相关比较
- 使用 `dudect-bencher` 做统计时序分析，验证两类输入（固定 vs 随机）无可检测的时序差异
- 常量时间属性必须在 **release 优化级别** 下测试（`subtle` 在 opt-level=0 下不保证）

---

## CI/CD 测试流水线

1. **rust-tests**：`cargo nextest run` + `cargo clippy -D warnings` + `cargo-llvm-cov`（LCOV）
2. **rust-fuzz**：每个 fuzz 目标限时 5 分钟
3. **rust-bench**：`cargo bench`，检测性能回退
4. **dart-tests**：`flutter test --coverage`（LCOV）
5. **integration-tests**：`flutter test integration_test/`（需 macOS runner 跑 iOS 模拟器）
6. **merge-coverage**：合并 Rust + Flutter LCOV → 上传 Codecov
