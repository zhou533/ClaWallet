# 工作流规范

## 开发流程

1. **Plan first** — 非简单任务使用 plan mode。安全相关功能必须经过设计评审。
2. **Branch per feature** — 在隔离分支上开发，禁止直接提交到 `main`。
3. **Test before commit** — 提交前所有测试必须通过。密码学/钱包逻辑必须有单元测试。
4. **Code review** — 完成主要步骤后使用 code-reviewer agent 审查。
5. **Conventional commits** — 提交信息格式：`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`。

## Git 规范

- 分支命名：`feat/<name>`, `fix/<name>`, `refactor/<name>`
- 一个 PR 只解决一个问题，保持 PR 体量小且可审查
- PR 描述中须包含变更目的和测试方案
- 合并策略：squash merge 到 main

