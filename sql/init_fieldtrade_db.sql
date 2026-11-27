-- ============================================================================
-- 智维贸通 (FieldTrade AI) - 华为云 RDS for MySQL 8.0 建表与演示测试数据脚本
-- 演示设备：SunFlow-10K-HYB (10kW 三相光储一体并网逆变器)
-- 包含内容：5张核心表 + 10个真实感故障码 + 10个备件HS编码与欧盟/美国清关合规规则 + 演示工单
-- 说明：HS编码与税率基于机电/电子零件常见6-8位归类与演示参考值，正式报关以目的国海关实时税则为准
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `fieldtrade_db`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE `fieldtrade_db`;

-- 1. 出口设备型号台账表
DROP TABLE IF EXISTS `knowledge_evolution_logs`;
DROP TABLE IF EXISTS `service_tickets`;
DROP TABLE IF EXISTS `fault_knowledge_base`;
DROP TABLE IF EXISTS `spare_parts_customs`;
DROP TABLE IF EXISTS `device_models`;

CREATE TABLE `device_models` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `model_code` VARCHAR(64) NOT NULL COMMENT '设备型号编码',
  `model_name_zh` VARCHAR(128) NOT NULL COMMENT '设备中文名称',
  `model_name_en` VARCHAR(128) NOT NULL COMMENT '设备英文名称',
  `category` VARCHAR(64) NOT NULL COMMENT '设备大类',
  `rated_power_kw` DECIMAL(8,2) DEFAULT NULL COMMENT '额定功率(kW)',
  `certifications` VARCHAR(255) DEFAULT NULL COMMENT '整机已获出口认证',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_model_code` (`model_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='出口机电设备型号台账';

-- 2. 备件 HS 归类与跨境清关合规规则表（国贸核心表）
CREATE TABLE `spare_parts_customs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sku` VARCHAR(64) NOT NULL COMMENT '备件SKU编码',
  `part_name_zh` VARCHAR(128) NOT NULL COMMENT '备件中文名',
  `part_name_en` VARCHAR(128) NOT NULL COMMENT '商业发票标准英文品名',
  `hs_code` VARCHAR(16) NOT NULL COMMENT 'HS编码(8位参考)',
  `unit_weight_kg` DECIMAL(8,3) NOT NULL COMMENT '单件毛重(kg)',
  `declared_value_usd` DECIMAL(10,2) NOT NULL COMMENT '保修清关参考申报货值(USD)',
  `contains_battery` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否含锂电池(1是/0否)',
  `has_rf_wireless` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否含无线射频模块(1是/0否)',
  `eu_tbt_requirements` VARCHAR(255) NOT NULL COMMENT '欧盟TBT合规认证与运输要求',
  `us_tbt_requirements` VARCHAR(255) NOT NULL COMMENT '美国TBT合规认证与运输要求',
  `eu_duty_rate_pct` DECIMAL(5,2) NOT NULL COMMENT '欧盟参考进口关税税率(%)',
  `us_duty_rate_pct` DECIMAL(5,2) NOT NULL COMMENT '美国参考进口关税税率(%)',
  `warranty_clause_en` VARCHAR(255) NOT NULL COMMENT '保修免费替换件标准英文清关声明',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sku` (`sku`),
  KEY `idx_hs_code` (`hs_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='备件HS归类与跨境清关合规规则库';

-- 3. 设备故障树知识库表（工科排障核心表）
CREATE TABLE `fault_knowledge_base` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `model_code` VARCHAR(64) NOT NULL COMMENT '关联设备型号',
  `fault_code` VARCHAR(32) NOT NULL COMMENT '设备报警代码',
  `severity` ENUM('LOW','MEDIUM','HIGH','CRITICAL') NOT NULL DEFAULT 'MEDIUM' COMMENT '故障等级',
  `symptom_zh` VARCHAR(255) NOT NULL COMMENT '中文故障现象',
  `symptom_en` VARCHAR(255) NOT NULL COMMENT '英文典型客户描述',
  `root_cause_zh` TEXT NOT NULL COMMENT '中文根因分析',
  `troubleshooting_steps_zh` TEXT NOT NULL COMMENT '中文分步排查指引',
  `troubleshooting_steps_en` TEXT NOT NULL COMMENT '英文分步排查指引(可直接发给客户)',
  `recommended_sku` VARCHAR(64) DEFAULT NULL COMMENT '锁定替换备件SKU',
  `hit_count` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT '历史命中次数(用于热点评估)',
  `verified_by_engineer` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否经工程师审核入库',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_model_fault` (`model_code`, `fault_code`),
  KEY `idx_recommended_sku` (`recommended_sku`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='设备故障树知识库';

-- 4. 跨境售后工单与清关单证台账表
CREATE TABLE `service_tickets` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `ticket_no` VARCHAR(32) NOT NULL COMMENT '工单编号',
  `customer_name` VARCHAR(128) NOT NULL COMMENT '海外客户/安装商名称',
  `dest_country` VARCHAR(16) NOT NULL COMMENT '目的国/地区(EU/US/DE/ES等)',
  `incoterm` VARCHAR(16) NOT NULL DEFAULT 'DAP' COMMENT '贸易术语(DAP/DDP/FOB)',
  `customer_lang` VARCHAR(16) NOT NULL DEFAULT 'en' COMMENT '客户语种',
  `model_code` VARCHAR(64) NOT NULL COMMENT '设备型号',
  `fault_code` VARCHAR(32) NOT NULL COMMENT '识别出的故障码',
  `raw_customer_input` TEXT NOT NULL COMMENT '客户原始外语描述',
  `ai_diagnosis_json` JSON DEFAULT NULL COMMENT 'AI诊断与多语种回复结果',
  `locked_sku` VARCHAR(64) DEFAULT NULL COMMENT '锁定备件SKU',
  `invoice_no` VARCHAR(64) DEFAULT NULL COMMENT '生成的商业发票号',
  `cache_hit` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否命中Redis缓存(1是/0否)',
  `latency_ms` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT '接口响应耗时(ms)',
  `status` ENUM('OPEN','DIAGNOSED','CUSTOMS_READY','SHIPPED','CLOSED') NOT NULL DEFAULT 'OPEN',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_no` (`ticket_no`),
  KEY `idx_status_country` (`status`, `dest_country`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='跨境售后工单与清关台账';

-- 5. 知识库自进化审计日志表
CREATE TABLE `knowledge_evolution_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `ticket_no` VARCHAR(32) NOT NULL COMMENT '来源工单号',
  `model_code` VARCHAR(64) NOT NULL,
  `fault_code` VARCHAR(32) NOT NULL,
  `engineer_name` VARCHAR(64) NOT NULL COMMENT '审核工程师',
  `action_type` ENUM('INSERT','UPDATE','REFRESH_CACHE') NOT NULL,
  `change_note` VARCHAR(255) DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='知识库自进化与缓存刷新日志';

-- ============================================================================
-- 插入演示数据
-- ============================================================================

INSERT INTO `device_models`
(`model_code`, `model_name_zh`, `model_name_en`, `category`, `rated_power_kw`, `certifications`)
VALUES
('SunFlow-10K-HYB', 'SunFlow 10kW 三相光储一体逆变器', 'SunFlow 10kW 3-Phase Hybrid Solar Inverter', '光伏储能逆变器', 10.00, 'CE (LVD/EMC/RED), VDE-AR-N 4105, UL 1741, FCC Part 15');

-- 10 个备件的 HS 编码、TBT 合规认证与欧美参考税率
INSERT INTO `spare_parts_customs`
(`sku`, `part_name_zh`, `part_name_en`, `hs_code`, `unit_weight_kg`, `declared_value_usd`, `contains_battery`, `has_rf_wireless`, `eu_tbt_requirements`, `us_tbt_requirements`, `eu_duty_rate_pct`, `us_duty_rate_pct`, `warranty_clause_en`)
VALUES
('SP-AC-SAMPL-01', '交流电网电压采样板', 'AC Grid Voltage Sampling PCB Assembly for Solar Inverter', '8504.9090', 0.350, 48.00, 0, 0, 'CE EMC/RoHS 2.0 符合性声明', 'FCC Part 15B 电磁兼容声明', 0.00, 0.00, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-DC-BUSCAP-04', '直流母线电解电容模组', 'DC-Link Aluminum Electrolytic Capacitor Module', '8532.2200', 1.250, 95.00, 0, 0, 'CE LVD/RoHS 2.0 声明', 'UL 810 元件合规声明', 0.00, 0.00, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-IGBT-MOD-07', '三相 IGBT 功率逆变模块', 'Three-Phase IGBT Power Transistor Module', '8541.2900', 0.680, 145.00, 0, 0, 'CE RoHS 2.0 / REACH SVHC 声明', '无特殊无线管制，需注明非军民两用民用光伏备件', 0.00, 0.00, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-ISO-SENS-12', '光伏组串绝缘阻抗检测板', 'PV String Insulation Resistance Detection Board', '9030.3390', 0.280, 62.00, 0, 0, 'CE EMC/LVD 及 RoHS 2.0', 'FCC Part 15B 通用电子部件声明', 0.00, 0.00, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-RCD-SENS-15', '高精度剩余电流(漏电)传感器', 'Residual Current (RCD) Leakage Sensor for Inverter', '9030.3390', 0.220, 54.00, 0, 0, 'CE EMC/RoHS 2.0，符合 IEC 62109-2', 'UL 1741 配套安全传感器声明', 0.00, 0.00, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-BMS-COMM-19', 'BMS 隔离 CAN/RS485 通信接口板(含备用纽扣锂电)', 'BMS Isolated CAN/RS485 Comm Board with RTC Coin Cell', '8537.1098', 0.310, 68.00, 1, 0, '含纽扣锂电：需提供 UN38.3 测试报告 + MSDS + 航空 PI970 标签', '含纽扣锂电：需符合 IATA PI970 Section II 及 UN38.3 运输文件', 2.10, 2.70, 'Free of Charge Warranty Replacement - Contains Lithium Button Cell (UN3481 PI970)'),
('SP-FAN-IP65-22', 'IP65 防护直流无刷散热风扇', 'IP65 Brushless DC Cooling Fan Assembly (24V)', '8414.5925', 0.550, 32.00, 0, 0, 'CE EMC/ErP 能效与 RoHS 2.0', 'UL 507 电机部件符合性声明', 2.30, 2.30, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-WIFI-DONG-26', 'Wi-Fi / 4G 无线数据采集棒', 'Wi-Fi and 4G LTE Wireless Data Logger Dongle', '8517.6200', 0.140, 42.00, 0, 1, '含无线射频：必须随附 CE RED (2014/53/EU) 符合性声明(DoC)', '含无线射频：必须标注 FCC ID 及 Part 15C/22/24 合规声明', 0.00, 0.00, 'Free of Charge Warranty Replacement - Wireless Logger with CE RED / FCC ID'),
('SP-AC-RELAY-31', '并网主继电器驱动与保护板', 'AC Grid-Tie Main Relay Driver PCB Assembly', '8536.4900', 0.490, 76.00, 0, 0, 'CE LVD/RoHS 2.0，符合 VDE 0126 继电器双冗余规范', 'UL 508 继电器组件合规声明', 2.30, 2.70, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only'),
('SP-SPD-TYPE2-38', '直流/交流二级浪涌保护器(防雷模块)', 'Type II DC/AC Surge Protection Device (SPD) Cartridge', '8536.3000', 0.420, 58.00, 0, 0, 'CE LVD / EN 50539-11 防雷合规声明', 'UL 1449 Type 2 SPD 符合性声明', 2.30, 2.70, 'Free of Charge Warranty Replacement Part - Value for Customs Purposes Only');

-- 10 个真实感光伏逆变器故障码与排障方案
INSERT INTO `fault_knowledge_base`
(`model_code`, `fault_code`, `severity`, `symptom_zh`, `symptom_en`, `root_cause_zh`, `troubleshooting_steps_zh`, `troubleshooting_steps_en`, `recommended_sku`, `hit_count`)
VALUES
('SunFlow-10K-HYB', 'Err-01', 'MEDIUM', '并网交流侧电压持续高于国家安全上限，逆变器脱网保护',
 'Inverter stops feeding grid at noon and shows Err-01 AC Overvoltage on the LCD.',
 '电网末端电压偏高、交流线缆过细导致压降过大，或逆变器交流电压采样板漂移。',
 '1. 用万用表实测并网点三相线电压是否超过 253V(相电压)；2. 检查交流断路器与零线接触是否松动；3. 若电网电压正常但屏幕读数偏差 >5V，判定为交流电压采样板损坏，需更换 SP-AC-SAMPL-01。',
 '1. Measure AC grid phase voltage at the breaker with a multimeter (normal <= 253V); 2. Check AC terminals and neutral wire tightness; 3. If grid voltage is normal but LCD reading deviates by >5V, replace the AC sampling board (SP-AC-SAMPL-01).',
 'SP-AC-SAMPL-01', 42),

('SunFlow-10K-HYB', 'Err-04', 'HIGH', '直流母线电压超过 1050V 硬件保护阈值，整机停机锁死',
 'Red alarm LED blinking, display shows Err-04 DC Bus Overvoltage after cloud passing.',
 '光伏组串串联块数过多导致低温开路电压超限，或内部直流母线电容模组老化鼓包导致稳压失效。',
 '1. 断开直流开关，测量每路 PV 组串开路电压是否超过 1000V；2. 重启逆变器观察空载母线电压是否异常飙升；3. 若 PV 输入正常仍报 Err-04，需更换直流母线电容模组 SP-DC-BUSCAP-04。',
 '1. Turn off DC isolator and verify each PV string Voc is below 1000V; 2. Reboot inverter and monitor bus voltage; 3. If PV input is within spec yet Err-04 persists, replace the DC-Link capacitor module (SP-DC-BUSCAP-04).',
 'SP-DC-BUSCAP-04', 58),

('SunFlow-10K-HYB', 'Err-07', 'CRITICAL', 'IGBT 功率模块内部温度传感器超过 95℃，触发过温停机',
 'Unit derates power then shuts down with Err-07 IGBT Over-Temperature even in shade.',
 '散热片积灰堵塞、环境密闭不通风，或 IGBT 模块导热硅脂干裂/内部 NTC 阻值漂移。',
 '1. 检查逆变器上下预留散热空间是否 >=30cm 并清理散热齿灰尘；2. 停机冷却 30 分钟后重启，查看 App 实时内部温度；3. 若冷机状态仍显示 >80℃，判定为 IGBT 模块及温感失效，需更换 SP-IGBT-MOD-07。',
 '1. Ensure >=30cm clearance and clean heatsink fins; 2. Power off for 30 mins to cool down and check temperature via app; 3. If cold-start reading still exceeds 80°C, replace the IGBT power module (SP-IGBT-MOD-07).',
 'SP-IGBT-MOD-07', 27),

('SunFlow-10K-HYB', 'Err-12', 'HIGH', '光伏阵列对地绝缘阻抗低于 100kΩ，禁止并网',
 'Inverter refuses to start every rainy morning and displays Err-12 Low Insulation Resistance.',
 '屋顶直流线缆破皮进水、MC4 接头受潮接地，或逆变器内部绝缘检测板受潮误报。',
 '1. 依次断开各路 PV 组串，定位故障组串并用兆欧表测量正负极对地阻值；2. 重点排查屋顶 MC4 接头防水胶圈；3. 若所有组串对地阻抗 >1MΩ 仍报 Err-12，需更换绝缘检测板 SP-ISO-SENS-12。',
 '1. Disconnect PV strings one by one to isolate the faulty string and test PV+/PV- to PE resistance; 2. Inspect rooftop MC4 connectors for water ingress; 3. If all strings measure >1MΩ yet Err-12 remains, replace the insulation board (SP-ISO-SENS-12).',
 'SP-ISO-SENS-12', 39),

('SunFlow-10K-HYB', 'Err-15', 'CRITICAL', '漏电流突变量超过 30mA 或稳态漏电流超 300mA，安全跳闸',
 'Sudden shutdown with Err-15 High Leakage Current (RCD Fault) during humid weather.',
 '光伏板边框接地不良产生对地寄生电容电流，或内部剩余电流传感器零点漂移。',
 '1. 检查逆变器壳体 PE 保护接地线阻抗是否合格；2. 逐路排查潮湿环境下的 PV 组串；3. 若空载（断开 PV 仅接电池）仍误报漏电，需更换高精度漏电流传感器 SP-RCD-SENS-15。',
 '1. Verify protective earth (PE) grounding continuity on chassis; 2. Isolate PV strings under damp conditions; 3. If fault triggers with PV disconnected, replace the RCD leakage sensor (SP-RCD-SENS-15).',
 'SP-RCD-SENS-15', 19),

('SunFlow-10K-HYB', 'Err-19', 'HIGH', '逆变器与高压储能锂电池 BMS 通信中断超时',
 'Battery icon disappeared and screen shows Err-19 BMS Communication Lost.',
 'CAN 通信网线线序（Pin4/Pin5）接反、终端电阻未拨码，或逆变器侧 BMS 通信接口板遭静电击穿。',
 '1. 核对 BMS 网线水晶头线序（CAN-H=Pin4, CAN-L=Pin5）并更换备用网线测试；2. 确认电池包地址拨码与协议选择一致；3. 若电池侧自检正常且换线无效，需更换 BMS 通信板 SP-BMS-COMM-19（注意：该备件含纽扣锂电，清关须附 UN38.3）。',
 '1. Verify CAN cable pinout (Pin4 CAN-H, Pin5 CAN-L) and test with a spare cable; 2. Confirm battery protocol settings; 3. If battery BMS is healthy, replace the BMS communication board (SP-BMS-COMM-19).',
 'SP-BMS-COMM-19', 51),

('SunFlow-10K-HYB', 'Err-22', 'MEDIUM', '外置直流散热风扇转速异常或堵转报警',
 'Loud rattling noise from bottom of inverter and warning Err-22 Fan Locked.',
 '风扇叶轮卷入树叶/昆虫异物卡死，或长期户外暴晒导致风扇轴承磨损卡滞。',
 '1. 彻底断电后拆下底部风扇防护网，清理异物并手动拨动扇叶检查阻力；2. 检查风扇 4-Pin 防水插头是否松脱；3. 若通电仍不转或异响严重，直接更换 IP65 散热风扇总成 SP-FAN-IP65-22。',
 '1. Power off completely, remove bottom fan grille, and clear debris; 2. Check the 4-pin waterproof fan connector; 3. If fan fails to spin smoothly after reboot, replace the IP65 cooling fan assembly (SP-FAN-IP65-22).',
 'SP-FAN-IP65-22', 33),

('SunFlow-10K-HYB', 'Err-26', 'LOW', '云端监控平台显示设备持续离线，采集棒红灯常亮',
 'Inverter is generating power normally but monitoring app shows offline and Err-26 Logger Disconnected.',
 '现场路由器更换 Wi-Fi 密码（仅支持 2.4GHz）、信号过弱，或无线数据采集棒射频芯片损坏。',
 '1. 确认现场 Wi-Fi 为 2.4GHz 频段且密码无特殊字符，尝试重新配网；2. 拔下底部 USB/RS485 采集棒静置 10 秒重插；3. 若指示灯全灭或无法搜到热点，需更换无线采集棒 SP-WIFI-DONG-26（含无线射频，欧美清关须附 CE RED / FCC ID）。',
 '1. Confirm router broadcasts 2.4GHz Wi-Fi and reconfigure network; 2. Unplug the bottom data logger for 10 seconds and reconnect; 3. If LED stays off or AP hotspot cannot be found, replace the Wi-Fi/4G logger dongle (SP-WIFI-DONG-26).',
 'SP-WIFI-DONG-26', 64),

('SunFlow-10K-HYB', 'Err-31', 'CRITICAL', '并网前自检发现交流主继电器触点粘连或无法吸合',
 'Inverter clicks repeatedly during startup and locks out with Err-31 Relay Self-Check Failure.',
 '电网频繁剧烈浪涌冲击导致主继电器触点烧蚀粘连，或继电器驱动电路三极管击穿。',
 '1. 断开交直流电源 5 分钟后重新上电，听机内是否有清脆吸合声；2. 检查零地电压是否超过 15V（零地电压过高会导致继电器误判）；3. 若零地电压正常仍报 Err-31，需更换并网主继电器板 SP-AC-RELAY-31。',
 '1. Power cycle both AC and DC sides for 5 minutes and listen for relay click; 2. Measure Neutral-to-Earth voltage (must be <15V); 3. If N-PE voltage is normal yet Err-31 persists, replace the AC relay driver board (SP-AC-RELAY-31).',
 'SP-AC-RELAY-31', 22),

('SunFlow-10K-HYB', 'Err-38', 'HIGH', '内置交/直流浪涌保护器（防雷模块）脱扣失效告警',
 'After a thunderstorm last night, inverter shows Err-38 SPD Failure warning.',
 '雷击感应过电压击穿压敏电阻，防雷器热脱扣窗口由绿色变为红色。',
 '1. 安全断电后打开接线腔盖板，目视检查防雷模块状态指示窗是否变红；2. 检查接地排连接是否烧黑松动；3. 确认指示窗变红后直接插拔更换二级防雷模块 SP-SPD-TYPE2-38。',
 '1. Safely isolate AC/DC power, open wiring cover, and check if the SPD indicator window turned red; 2. Inspect grounding bar connections; 3. Replace the Type II SPD cartridge (SP-SPD-TYPE2-38).',
 'SP-SPD-TYPE2-38', 16);

-- 预置 3 条演示历史工单（供看板与工单列表开箱即展示）
INSERT INTO `service_tickets`
(`ticket_no`, `customer_name`, `dest_country`, `incoterm`, `customer_lang`, `model_code`, `fault_code`, `raw_customer_input`, `locked_sku`, `invoice_no`, `cache_hit`, `latency_ms`, `status`)
VALUES
('FT-20261125-001', 'SolarTech GmbH (Munich)', 'EU', 'DDP', 'en', 'SunFlow-10K-HYB', 'Err-04',
 'Hi support, our 10kW hybrid inverter tripped with Err-04 after a sudden sun burst. PV Voc is 880V.',
 'SP-DC-BUSCAP-04', 'CI-EU-20261125-001', 0, 2840, 'CLOSED'),
('FT-20261126-002', 'Iberia Sun Energy SL (Madrid)', 'EU', 'DAP', 'es', 'SunFlow-10K-HYB', 'Err-19',
 'Hola, el inversor muestra Err-19 y no detecta la batería de litio después de cambiar el cable CAN.',
 'SP-BMS-COMM-19', 'CI-EU-20261126-002', 1, 68, 'CUSTOMS_READY'),
('FT-20261127-003', 'SunPeak Installers LLC (Texas)', 'US', 'DDP', 'en', 'SunFlow-10K-HYB', 'Err-26',
 'Monitoring app went offline 2 days ago, logger LED is completely dead and displays Err-26.',
 'SP-WIFI-DONG-26', 'CI-US-20261127-003', 1, 54, 'SHIPPED');

INSERT INTO `knowledge_evolution_logs`
(`ticket_no`, `model_code`, `fault_code`, `engineer_name`, `action_type`, `change_note`)
VALUES
('FT-20261125-001', 'SunFlow-10K-HYB', 'Err-04', '张工(高级售后)', 'REFRESH_CACHE', '确认高温工况下母线电容容值衰减特征，更新排障步骤并刷新华为云Redis热点缓存');
