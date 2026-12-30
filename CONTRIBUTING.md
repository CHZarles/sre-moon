# 贡献指南

- 核心逻辑只写 MoonBit（`core/`），shell 钩子保持薄，不放解释逻辑。
- 新增命令/参数解释请加到 `core/data.mbt`，并在 `core/core_test.mbt` 补测试。
- 提交前跑通：`moon fmt && moon check && moon test`。
- 未知命令/选项如实报告，不编造解释；永不执行被解释的命令。
