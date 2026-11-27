---
name: fieldtrade-fault-diagnoser
description: 跨境机电设备多语种故障诊断与知识库自进化技能。当用户提供海外客户的设备报错描述、报警面板照片/报错码（如 Err-04、Err-19），或需要将已确认的排障方案沉淀入库并刷新缓存时触发。
---

# 智维贸通 · 故障诊断与知识沉淀技能（FieldTrade Fault Diagnoser）

本技能负责将海外客户提交的多语种故障描述或报警截图转化为结构化的中文工程诊断结论，并锁定需寄送的替换备件 SKU，为下游清关技能 `fieldtrade-customs-packager` 提供输入。

## 执行流程

1. **提取核心参数**：
   - 从用户输入（或上传的报警面板照片）中识别：
     - `model_code`：设备型号（默认演示型号为 `SunFlow-10K-HYB`）。
     - `fault_code`：标准故障代码（格式如 `Err-01`、`Err-04`、`Err-19`）。
     - `customer_lang`：客户语种（如 `en`、`es`、`de`）。
2. **查阅本地参考手册**：
   - 如需核对故障现象与排查规范，按需读取 `references/sunflow_10k_manual.md`。
3. **调用确定性检索脚本（优先查缓存，再查 RDS）**：
   - 运行脚本查询故障树与关联备件 SKU：
     ```bash
     python3 scripts/lookup_fault.py --action query --model SunFlow-10K-HYB --fault Err-04
     ```
   - 若配置了环境变量 `REDIS_HOST` 与 `MYSQL_HOST`，脚本会自动走「华为云 Redis Cache-Aside 热点缓存 -> 华为云 RDS MySQL」链路并递增命中计数；未配置云端环境变量时，自动切换内置演示库以便开箱即测。
4. **输出双视角诊断结果**：
   - **给国内工程师看**：故障等级、中文根因分析、排查步骤、**锁定备件 SKU**、响应耗时与缓存命中状态。
   - **给海外客户看**：用客户母语（`customer_lang`）润色生成礼貌、清晰的分步自查指引。
   - 若已锁定备件 SKU，主动提示用户可继续调用 `/fieldtrade-customs-packager` 生成目的国清关单证。
5. **知识沉淀与缓存刷新（当工程师确认新方案时）**：
   - 执行写回命令更新 RDS 故障树并失效对应 Redis 缓存：
     ```bash
     python3 scripts/lookup_fault.py --action commit --model SunFlow-10K-HYB --fault Err-04 --note "更新高温电容排查步骤"
     ```
