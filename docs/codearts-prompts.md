# 「智维贸通（FieldTrade AI）」华为云码道 CodeArts 开发 Prompt 清单与建表指南

> 适用赛事：第十一届华为 ICT 大赛中国创新赛（赛题 1：基于华为云产品打造 AI 创新应用）
>
> 核心技术栈：Vue 3 + TypeScript（前端） / Python FastAPI（后端） / 华为云 RDS for MySQL / 华为云分布式缓存 Redis / 多模态大模型 API / 华为云码道 CodeArts 代码智能体 & Skills

## 一、开发前准备（3 分钟）

1. 下载并登录 **华为云码道 CodeArts IDE**，切换至「内置 > 智能体」模式。

2. 在「设置 > 技能与规则 > 市场」中确认已启用华为云云服务开通与部署相关 Skills（如 RDS、Redis、ECS/CCE/函数部署类技能）。

3. 准备一个多模态大模型 API Key（用于识别设备报警照片与多语种排障推理，如华为云 ModelArts MaaS 或兼容 OpenAI 协议的模型接口），写入 `.env`。

## 二、分阶段开发 Prompt 清单（直接复制喂给码道智能体）

### 阶段 1：规范驱动开发——生成项目骨架与需求规格（需求理解环节）

```
请使用规范驱动开发模式，帮我设计并初始化一个名为 FieldTrade AI（智维贸通）的全栈 Web 应用，解决中国机电制造企业出海后的“多语种设备售后故障排查 + 保修备件跨境清关单证生成”痛点。

技术栈要求：
- 前端：Vue 3 + Vite + Element Plus + ECharts（用于量化监控看板）
- 后端：Python 3.11 + FastAPI + SQLAlchemy (asyncmy) + redis-py (asyncio) + ReportLab（生成英文商业发票 PDF）
- 数据库：华为云 RDS for MySQL 8.0
- 缓存与队列：华为云分布式缓存 Redis

请先生成：
1. 清晰的目录结构（frontend/ 与 backend/ 分离）；
2. docs/PRD.md（包含 3 大核心模块：多模态故障诊断引擎、备件 HS 归类与清关合规引擎、Redis 缓存加速与 RDS 知识自进化底座）；
3. docs/API_SPEC.md（包含故障诊断、拍照识码、备件清关测算、PDF 单证导出、知识沉淀入库、量化看板统计 6 个核心接口的入参与出参定义）。

```

### 阶段 2：调用 Skills 快速开通华为云 RDS 与 Redis（云资源开通环节）

```
请调用已安装的华为云资源管理 Skills，帮我完成以下云服务的快速开通与连接配置：
1. 创建一个按需计费的基础规格华为云 RDS for MySQL 8.0 实例（数据库名：fieldtrade_db，字符集 utf8mb4）；
2. 创建一个基础规格的华为云分布式缓存 Redis 实例；
3. 自动检查安全组端口（3306 / 6379）连通性，并在 backend/.env.example 中生成标准环境变量模板：
   MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DB,
   REDIS_HOST, REDIS_PORT, REDIS_PASSWORD, LLM_API_KEY, LLM_BASE_URL。

```

### 阶段 3：生成后端核心业务与 RDS/Redis 联动代码（代码生成环节）

```
请根据 docs/API_SPEC.md 和我项目根目录下的 `智维贸通_光伏逆变器演示数据_含HS清关规则.sql`，生成 backend/ 完整可运行代码，重点实现以下 3 个模块：

1. 模块 1（POST /api/v1/diagnose）：
   - 接收 device_model、fault_code（或上传报警面板截图 image_base64）、customer_lang（en/es/de）、customer_desc、dest_country（EU/US）。
   - 若上传了图片，调用多模态模型提取设备型号与报错码。
   - 查询 RDS 中设备维修手册与故障树，调用大模型生成：
     (a) 给国内工程师看的中文根因分析与锁定备件 SKU；
     (b) 可直接发送给海外客户的母语分步排查指南。

2. 模块 2（POST /api/v1/customs/prepare & GET /api/v1/customs/invoice/{ticket_id}）：
   - 根据模块 1 锁定的 spare_part_sku 与目的国（EU/US），查询 RDS 中的 HS 编码、TBT 合规认证要求（如 CE/RED/FCC/RoHS/UN3481）、参考最惠国关税税率及 Incoterms（DAP/DDP）成本估算。
   - 使用 ReportLab 生成可下载的英文 Commercial Invoice（含“No Commercial Value - Warranty Replacement Only / Customs Value Only”保修免税声明）。

3. 模块 3（Redis Cache-Aside 与知识库自进化）：
   - 对高频故障诊断和备件 HS/税率查询采用 Redis Cache-Aside（Key 格式：`diag:{device_model}:{fault_code}:{dest_country}`，TTL 24 小时），命中后直接返回并递增 Redis 统计计数器（`metrics:cache_hit`、`metrics:cache_miss`、`metrics:tokens_saved`、`metrics:avg_latency_ms`）。
   - 提供 POST /api/v1/knowledge/commit 接口：工程师确认新方案后写入 RDS 并主动删除/刷新对应 Redis 缓存。
   - 提供 GET /api/v1/metrics/dashboard 接口：返回缓存命中率、估算节省 Token 比例、平均响应耗时（命中 vs 未命中）、各目的国清关预警分布。

```

### 阶段 4：生成前端双视角工作台与量化监控大屏（代码生成环节）

```
请在 frontend/ 中生成美观、专业的工业科技风 Web 工作台（Vue 3 + Element Plus + ECharts），包含 3 个主页面：
1. 【AI 排障与备件联动台】：
   - 左侧输入区：支持选择预设设备（SunFlow-10K-HYB）、输入外语故障描述/报错码或拖拽上传报警面板照片、选择目的国（欧盟 EU / 美国 US）与贸易术语（DAP / DDP）。
   - 右侧分栏结果区：上半部分展示“中文工程诊断 + 母语客户回复草稿（一键复制）”；下半部分自动带出“锁定备件 SKU + 8 位 HS 编码 + TBT 认证/电池预警标签 + 关税估算 + 一键导出英文清关商业发票 PDF”。
   - 底部提供“一键沉淀至 RDS 知识库并刷新 Redis 缓存”按钮。
2. 【工单与知识库管理】：展示 RDS 中的设备故障树、备件 HS 规则库与历史工单列表，支持检索与新增案例。
3. 【量化效能监控看板】：用 ECharts 实时可视化展示 Redis 缓存命中率、毫秒级响应耗时对比（缓存命中 vs 实时推理）、大模型 Token 成本节省比例，方便比赛路演直接截图和现场演示。

```

### 阶段 5：自动化测试、排障修复与一键云端部署（项目构建、问题修复与部署上线环节）

```
请完成以下构建与部署任务：
1. 为 backend/ 核心接口（缓存命中/未命中、HS 规则校验、PDF 商业发票生成）编写 pytest 单元测试并执行，若发现连接超时、编码异常或字段校验错误，请直接定位并给出 Diff 修复；
2. 编写 Dockerfile 与 docker-compose.yml（前端 Nginx 反向代理 /api 至 FastAPI 后端）；
3. 调用华为云部署相关 Skills，将前后端打包部署至华为云，执行健康检查 `/health`（验证 RDS 与 Redis 均返回 connected），并输出公网访问地址。

```

## 三、核心数据库表结构概览（华为云 RDS for MySQL 8.0）

完整的建表语句与 10 组真实感演示数据已打包在配套文件 **`智维贸通_光伏逆变器演示数据_含HS清关规则.sql`** 中，包含以下 5 张核心表：

| 表名 | 核心用途 | 对应模块 | 
| ----- | ----- | ----- | 
| `device_models` | 出口机电设备型号台账（型号、额定功率、出口市场认证） | 模块 1 / 模块 3 | 
| `fault_knowledge_base` | 设备故障树知识库（报错码、中英文现象、根因、排查步骤、关联备件 SKU） | 模块 1 / 模块 3 | 
| `spare_parts_customs` | 备件国贸清关规则库（HS 编码、TBT 认证/涉电池预警、欧美参考税率、清关声明要点） | 模块 2 | 
| `service_tickets` | 跨境售后工单与清关单证台账（客户外语原话、AI 诊断结果、缓存命中标记、耗时、发票号） | 模块 1 / 2 / 3 | 
| `knowledge_evolution_logs` | 知识库自进化审计日志（工程师沉淀新解法与 Redis 缓存刷新记录） | 模块 3 | 

导入方法（开通华为云 RDS 后执行一行命令即可完成建表+演示数据导入）：

```
mysql -h <你的华为云RDS内网或公网IP> -P 3306 -u root -p < 智维贸通_光伏逆变器演示数据_含HS清关规则.sql

```