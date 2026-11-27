# 光伏逆变器备件 HS 编码与欧美 TBT 清关合规规则库

> 说明：以下 HS 编码（8 位）与最惠国参考税率用于跨境售后保修件合规预警与成本估算演示，正式报关需以目的国海关实时税则及产品实物成分为准。

## 1. 重点高风险清关红线（务必拦截提示）
- **含锂电池部件（如含 RTC 纽扣锂电的通信板 `SP-BMS-COMM-19`）**：空运/快递必须随附 `UN38.3` 测试报告、MSDS 及航空 `IATA PI970 Section II` 合规标签，否则极大概率被航司安检扣货退运。
- **含无线射频模块（如 `SP-WIFI-DONG-26`）**：发往欧盟必须附 `CE RED (2014/53/EU)` 符合性声明（DoC）；发往美国必须在箱单/发票标注 `FCC ID` 及 Part 15 合规声明。
- **保修期免费替换件声明**：商业发票必须注明 `"Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"`，并标明仅作清关申报的参考货值（Customs Value Only），避免被按全额新品交易重复征税。

## 2. 备件清关规则速查表

| SKU | 英文品名 | 参考 HS 编码 | 欧盟税率 | 美国税率 | 特殊监管预警 |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `SP-AC-SAMPL-01` | AC Grid Voltage Sampling PCB | `8504.9090` | 0.0% | 0.0% | CE EMC / FCC 15B |
| `SP-DC-BUSCAP-04` | DC-Link Capacitor Module | `8532.2200` | 0.0% | 0.0% | CE LVD / UL 810 |
| `SP-IGBT-MOD-07` | Three-Phase IGBT Power Module | `8541.2900` | 0.0% | 0.0% | RoHS 2.0 / REACH |
| `SP-ISO-SENS-12` | PV String Insulation Board | `9030.3390` | 0.0% | 0.0% | CE EMC / FCC 15B |
| `SP-RCD-SENS-15` | Residual Current Leakage Sensor | `9030.3390` | 0.0% | 0.0% | IEC 62109-2 / UL 1741 |
| `SP-BMS-COMM-19` | BMS Isolated Comm Board | `8537.1098` | 2.1% | 2.7% | **含纽扣锂电 (UN38.3/PI970)** |
| `SP-FAN-IP65-22` | IP65 Brushless DC Cooling Fan | `8414.5925` | 2.3% | 2.3% | CE ErP / UL 507 |
| `SP-WIFI-DONG-26` | Wi-Fi/4G Wireless Data Logger | `8517.6200` | 0.0% | 0.0% | **含无线射频 (CE RED/FCC ID)** |
| `SP-AC-RELAY-31` | AC Main Relay Driver PCB | `8536.4900` | 2.3% | 2.7% | VDE 0126 / UL 508 |
| `SP-SPD-TYPE2-38` | Type II Surge Protection Device | `8536.3000` | 2.3% | 2.7% | EN 50539-11 / UL 1449 |
