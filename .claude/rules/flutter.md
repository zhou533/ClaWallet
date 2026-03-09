# Flutter/Dart 开发规范

## 格式化与静态分析

- 所有代码必须通过 `dart format` 格式化（行宽 80）
- 使用 `flutter_lints`（或 `very_good_analysis`）作为 lint 规则基础
- `dart analyze` 零警告零 info
- CI 中运行 `dart format --set-exit-if-changed` + `dart analyze --fatal-infos`

## 架构模式

- 状态管理：统一使用一种方案（Riverpod / Bloc），不要混用
- 分层架构：`presentation` → `application` → `domain` → `data`
  - `presentation`：Widget、Page、UI 组件
  - `application`：业务逻辑（Provider / Cubit）
  - `domain`：实体、值对象、接口定义
  - `data`：仓库实现、数据源、FFI 调用
- 依赖方向：外层依赖内层，内层不依赖外层

## Dart 编码风格

- 优先使用不可变数据：`final` 变量、`freezed` 生成不可变模型
- 使用 `sealed class`（Dart 3）或 `freezed` union 做状态建模
- 避免 `dynamic` 类型，所有变量和函数须有明确类型声明
- 使用 `typedef` 为复杂函数签名或回调定义别名
- 空安全（null safety）：不使用 `!` 强制非空，除非有充分理由
- 集合操作优先用 `map/where/fold` 而非手动循环

## Widget 规范

- 单个 Widget 的 `build()` 方法不超过 80 行；超过时拆分为子 Widget
- 优先使用 `const` 构造函数
- 避免在 `build()` 中做计算或 I/O；计算放在状态管理层
- 使用 `Key` 的场景：列表项、动画 Widget、需要保持状态的条件渲染

## 路由与导航

- 使用声明式路由（`go_router` 或等价方案）
- 路由路径定义为常量，集中管理
- 深层链接和恢复状态须测试覆盖

## 错误处理

- 网络/IO 操作使用 `Result` 模式（`dartz` Either 或自定义 sealed class）
- 不要裸 `catch (e)`——捕获具体异常类型
- 全局错误边界：`FlutterError.onError` + `PlatformDispatcher.instance.onError`
- 用户可见的错误信息须本地化，不暴露技术细节

## 性能

- 避免不必要的 rebuild：用 `const` Widget、`Selector`、`select` 等
- 长列表使用 `ListView.builder` / `SliverList`，不要一次性构建所有子项
- 图片使用缓存（`cached_network_image`）和合适的分辨率
- 使用 DevTools 的 Performance 面板定期检查掉帧

## 国际化

- 使用 `flutter_localizations` + `intl` 或 `slang`
- 所有面向用户的字符串不得硬编码
- 金额显示使用 `NumberFormat`，地址显示使用固定格式

## 资产与依赖

- `pubspec.lock` 必须提交到版本控制
- 第三方包选择标准：pub.dev 评分、维护频率、null safety 支持、许可证兼容
- 安全敏感路径（密钥输入、交易签名）尽量减少第三方依赖
