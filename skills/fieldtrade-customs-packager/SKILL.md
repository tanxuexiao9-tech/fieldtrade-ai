---
name: fieldtrade-customs-packager
description: 跨境机电备件 HS 编码归类、TBT 合规预警与保修清关商业发票生成技能。当锁定需寄送的替换备件 SKU，需要查询欧美清关认证要求、估算关税或生成英文 Commercial Invoice 时触发。
---

# 智维贸通 · 备件清关合规与单证生成技能（FieldTrade Customs Packager）

本技能承接上游 `fieldtrade-fault-diagnoser` 锁定的备件 SKU，自动完成国际贸易合规风控与标准英文清关商业发票生成，避免备件因漏报锂电池/无线电认证或申报声明不规范而滞留海关。

## 执行流程

1. **确认输入参数**：
   - `sku`：替换备件编码（如 `SP-BMS-COMM-19`、`SP-WIFI-DONG-26`、`SP-DC-BUSCAP-04`）。
   - `dest`：目的国/地区（`EU` 欧盟 或 `US` 美国）。
   - `incoterm`：贸易术语（默认 `DDP`，可选 `DAP`）。
   - `customer`：收货海外客户名称（如 `SolarTech GmbH (Munich)`）。
2. **查阅国贸合规红线**：
   - 如需核对备件 HS 归类依据或 TBT 技术贸易壁垒条款，读取 `references/hs_tbt_rules.md`。
3. **运行确定性清关核算与出单脚本**：
   - 严禁大模型自行估算关税或编造 HS 编码，必须执行脚本：
     ```bash
     python3 scripts/build_invoice.py --sku SP-BMS-COMM-19 --dest EU --incoterm DDP --customer "Iberia Sun Energy SL"
     ```
   - 脚本会返回：8 位参考 HS 编码、TBT 认证与危险品运输预警（如是否含锂电 `UN38.3 / PI970`、无线射频 `CE RED / FCC ID`）、参考关税金额、以及生成的英文商业发票文件（优先输出 PDF，缺少 ReportLab 时自动降级输出可打印 HTML）。
4. **向用户呈现合规核查清单**：
   - 明确标出必须随箱附带的合规文件（若涉及锂电或无线射频，需重点高亮警示），并给出生成的商业发票路径与发票号。
