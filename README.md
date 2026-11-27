# 智维贸通（FieldTrade AI）

> **面向跨境机电制造出海的「AI 设备排障 + 备件清关合规」智能体技能集（Agent + Skills）**  
> 第十一届华为 ICT 大赛中国创新赛（赛题 1：基于华为云产品打造 AI 创新应用）参赛开源工程

[![Huawei Cloud](https://img.shields.io/badge/Huawei%20Cloud-CodeArts%20%7C%20RDS%20%7C%20Redis-red)](https://support.huaweicloud.com/productdesc-codeartsagent/codeartsagent_pd_0001.html)
[![Python](https://img.shields.io/badge/Python-3.10%2B-blue)](https://www.python.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## 痛点与设计理念

中国光伏逆变器、数控机床、储能设备企业出海后，售后往往卡在两段割裂的流程上：
1. **工科排障慢**：海外客户用外语发来故障描述或报警截图，国内工程师需翻查翻译软件与数百页中文手册。
2. **国贸清关难**：锁定替换备件后，工程师不了解目的国 HS 编码、锂电池（`UN38.3 / PI970`）或无线射频（`CE RED / FCC ID`）合规红线，导致备件滞留海关。

本项目采用 **“Agent 负责模糊推理与调度 + Skills 负责确定性执行与行业规则”** 的架构，将核心能力封装为两个可复用的标准 Skill，既可在 **华为云码道 CodeArts IDE** 中通过 `/skill` 直接唤醒，也可作为后端核心引擎对接华为云 **RDS for MySQL** 与 **分布式缓存 Redis**。

## 整体架构

```mermaid
graph LR
    U[海外客户 / 售后工程师] --> A[华为云码道 CodeArts Agent]
    A -->|/fieldtrade-fault-diagnoser| S1[Skill 1: 多语种故障诊断]
    A -->|/fieldtrade-customs-packager| S2[Skill 2: 备件HS归类与清关出单]
    S1 --> R[(华为云 Redis 热点缓存)]
    S1 --> M[(华为云 RDS MySQL 故障树)]
    S2 --> M2[(备件 HS / TBT 规则库)]
    S2 --> P[英文商业发票 PDF]
```

## 仓库结构

```text
fieldtrade-ai/
├── README.md                              # 项目说明文档
├── LICENSE                                # MIT 开源协议
├── .gitignore                             # Git 忽略规则（防泄露密钥与临时产物）
├── .env.example                           # 华为云 RDS / Redis 环境变量模板
├── requirements.txt                       # Python 依赖清单
├── skills/                                # 华为云码道标准 Skill 技能集（可直接打包导入）
│   ├── fieldtrade-fault-diagnoser/        # 技能 1：故障诊断与知识自进化
│   │   ├── SKILL.md
│   │   ├── references/sunflow_10k_manual.md
│   │   └── scripts/lookup_fault.py
│   └── fieldtrade-customs-packager/       # 技能 2：备件 HS 归类与商业发票生成
│       ├── SKILL.md
│       ├── references/hs_tbt_rules.md
│       └── scripts/build_invoice.py
├── sql/
│   └── init_fieldtrade_db.sql             # 5 张核心表 + 10 组逆变器故障与清关演示数据
├── docs/
│   └── codearts-prompts.md                # 华为云码道 CodeArts 全栈开发 Prompt 清单
└── tests/
    └── test_skills.py                     # 技能脚本自动化单元测试
```

## 快速开始

### 1. 本地开箱体验（无需云资源即可跑通）

```bash
git clone https://github.com/<your-username>/fieldtrade-ai.git
cd fieldtrade-ai
pip install -r requirements.txt

# 1. 测试故障诊断 Skill（模拟客户报 Err-19）
python3 skills/fieldtrade-fault-diagnoser/scripts/lookup_fault.py --action query --model SunFlow-10K-HYB --fault Err-19

# 2. 测试清关合规 Skill（生成欧盟 DDP 商业发票 PDF）
python3 skills/fieldtrade-customs-packager/scripts/build_invoice.py --sku SP-BMS-COMM-19 --dest EU --incoterm DDP --customer "Iberia Sun Energy SL" --out-dir ./output

# 3. 运行单元测试
python3 -m unittest discover -s tests -v
```

### 2. 导入华为云码道 CodeArts IDE

1. 将 `skills/` 目录下的 `fieldtrade-fault-diagnoser` 与 `fieldtrade-customs-packager` 两个文件夹打包为 `.zip`（小于 5MB）。
2. 打开华为云码道 IDE 右上角 **「设置 > 技能与规则 > 导入」** 上传压缩包。
3. 在智能体对话窗输入：
   > `/fieldtrade-fault-diagnoser` `/fieldtrade-customs-packager` 客户反馈 SunFlow-10K-HYB 报 Err-19，准备从中国寄替换件到德国，请完成诊断并生成清关商业发票。

### 3. 接入华为云 RDS for MySQL 与 Redis

```bash
cp .env.example .env
# 在 .env 中填入你的华为云 RDS 与 Redis 连接信息，导入初始数据：
mysql -h <RDS_HOST> -P 3306 -u root -p < sql/init_fieldtrade_db.sql
```

脚本检测到 `MYSQL_HOST` 与 `REDIS_HOST` 后，将自动切换至 **华为云 Redis Cache-Aside 缓存 + RDS 持久化** 模式。

## 免责声明

`sql/init_fieldtrade_db.sql` 与 `references/hs_tbt_rules.md` 中的 HS 编码及关税税率仅用于技术演示与合规预警参考，实际跨境报关请以目的国海关实时税则及货物实物成分为准。
