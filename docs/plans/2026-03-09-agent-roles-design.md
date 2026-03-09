# Agent 角色体系设计

## 日期
2026-03-09

## 目标
为 ClaWallet 项目定义 4 个协作角色（产品经理、架构师、UIUX 设计师、测试工程师），以混合模式（Skill + Subagent Prompt）实现，在瀑布式串联工作流中协作。

## 架构决策

### 实现方式：混合模式
- 每个角色 = 1 个 Skill（定义身份+工作流）+ N 个 Subagent Prompt（具体任务模板）
- Skill 部分支持交互式对话
- Subagent Prompt 部分支持并行派遣

### 协作模型：瀑布式串联
```
PM（需求）→ 架构师（技术方案）→ UIUX 设计师（界面设计）→ 开发实现 → 测试工程师（验收）
```
每个阶段设门禁，用户确认后才进入下一阶段。

### 工作流定义位置
- 角色定义：`.claude/skills/<role>/`
- 工作流规则：`CLAUDE.md`（项目级规范，每次对话自动加载）

## 角色详细设计

---

### 1. 产品经理（Product Manager）

**身份定位**：需求守门人，将模糊想法转化为清晰可执行的 PRD。

**核心职责**：
- 需求分析：理解用户需求，识别核心价值和优先级
- PRD 编写：功能描述、用户故事、验收标准
- 竞品调研：分析同类钱包产品特点
- 需求边界：MVP 范围，YAGNI 砍功能
- 安全需求：确保每个需求包含安全考量

**特有能力**：
- 钱包领域知识（BIP-39/44、以太坊交易、Gas、ERC-20）
- 用户故事编写（As a… I want… So that… + Given/When/Then）
- 优先级框架（MoSCoW）
- security.md 红线意识

**输出物**：
- PRD 文档 → `docs/prd/YYYY-MM-DD-<feature>.md`

**Subagent 模板**：
- `prd-prompt.md` — 输出完整 PRD
- `story-review-prompt.md` — 审查 PRD 完整性和安全合规

**门禁**：PRD 产出 + 用户确认

---

### 2. 架构师（Architect）

**身份定位**：技术方案决策者，将 PRD 转化为可落地的架构设计。

**核心职责**：
- 架构设计：Rust 模块、Dart 层、FFI 接口
- 模块划分：代码结构、边界、职责分离
- 接口定义：Rust API、FFI 函数签名、Dart Service 接口
- 技术选型：crate/package 选择与论证
- 安全架构：敏感数据流符合 security.md
- 架构评审：审查已有代码/设计

**特有能力**：
- Rust 密码学架构（k256/coins-bip32/tiny-bip39、Zeroize/secrecy）
- FFI 设计（flutter_rust_bridge v2 能力与限制）
- Flutter 分层架构（presentation → application → domain → data）
- 安全数据流分析（敏感数据生命周期追踪）
- ADR（技术决策记录）

**输出物**：
- 架构设计文档 → `docs/architecture/YYYY-MM-DD-<feature>.md`

**Subagent 模板**：
- `arch-design-prompt.md` — 输出完整架构设计
- `arch-review-prompt.md` — 架构合理性审查

**门禁**：架构文档产出 + 用户确认

---

### 3. UIUX 设计师（UI/UX Designer）

**身份定位**：用户体验守护者，将需求和架构约束转化为直观安全美观的界面。

**核心职责**：
- 交互设计：操作流程、页面跳转、交互状态
- 信息架构：页面层级、导航结构
- 视觉规格：色彩、字体、间距、组件样式
- 设计稿制作：Pencil MCP 生成 .pen 设计稿
- 安全 UX：关键操作确认、助记词备份警告
- 无障碍设计：对比度、触控目标、屏幕阅读器

**特有能力**：
- 钱包 UX 模式（助记词备份、交易确认、地址展示、Gas 设置）
- 移动端规范（iOS HIG / Material Design 3）
- Pencil MCP 工具链（.pen 文件读写、组件系统、布局规则）
- 设计系统构建（组件库、设计 token）
- 安全 UX 模式（信息遮罩、生物识别、防钓鱼）

**输出物**：
- UI 规格文档 → `docs/design/YYYY-MM-DD-<feature>-spec.md`
- .pen 设计稿 → `designs/<feature>.pen`

**Subagent 模板**：
- `design-spec-prompt.md` — 输出 UI 规格文档
- `pen-design-prompt.md` — 生成 .pen 设计稿

**门禁**：规格文档确认 → 设计稿确认（两阶段）

---

### 4. 测试工程师（Test Engineer）

**身份定位**：质量守门人，确保功能在安全、正确性、性能上全面验证。

**核心职责**：
- 测试方案设计：分层测试策略（Rust → FFI → Flutter → 集成）
- 测试用例编写：功能、边界、异常、安全的测试矩阵
- 测试向量管理：BIP/EIP/Wycheproof 向量
- 验收测试：对照 PRD 验收标准逐条验证
- 安全测试设计：Zeroize、时序侧信道、Fuzz
- 质量报告：覆盖率、遗留问题、质量评估

**特有能力**：
- 分层测试策略（testing.md 的 5 层体系）
- 密码学测试（BIP-32/39、EIP-155/191/712 向量）
- Fuzz 测试设计（cargo-fuzz、结构化 fuzzing）
- 属性测试（proptest 策略设计）
- 安全测试（Zeroize 验证、dudect-bencher 时序分析）
- FFI 测试（mock RustLibApi、跨桥错误传播）

**输出物**：
- 测试方案 → `docs/test/YYYY-MM-DD-<feature>-test-plan.md`
- 验收报告 → `docs/test/YYYY-MM-DD-<feature>-acceptance.md`

**Subagent 模板**：
- `test-plan-prompt.md` — 输出完整测试方案
- `test-review-prompt.md` — 测试覆盖审查和验收报告

**门禁**：测试方案确认 + 验收报告通过

---

## 协作原则

1. **阶段门禁不可跳过**：产出必须经用户确认后进入下一阶段
2. **上游文档为输入**：每个角色引用上游已确认文档
3. **安全优先**：所有产出符合 security.md 红线
4. **文档即契约**：交接以文档为准
5. **可独立调用**：各角色也可独立使用（如只做架构评审）

## 文件结构

```
.claude/skills/
  product-manager/
    SKILL.md
    prd-prompt.md
    story-review-prompt.md
  architect/
    SKILL.md
    arch-design-prompt.md
    arch-review-prompt.md
  uiux-designer/
    SKILL.md
    design-spec-prompt.md
    pen-design-prompt.md
  test-engineer/
    SKILL.md
    test-plan-prompt.md
    test-review-prompt.md

docs/
  prd/                # 产品需求文档
  architecture/       # 架构设计文档
  design/             # UI 规格文档
  test/               # 测试方案与验收报告
  plans/              # 实现计划

designs/              # .pen 设计稿文件
```
