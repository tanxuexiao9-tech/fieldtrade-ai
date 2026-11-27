# SunFlow-10K-HYB 故障代码与备件映射参考手册

适用型号：`SunFlow-10K-HYB`（10kW 三相光储一体并网逆变器）  
整机认证：`CE (LVD/EMC/RED)`, `VDE-AR-N 4105`, `UL 1741`, `FCC Part 15`

| 故障码 | 等级 | 中文故障现象 | 核心排查要点 | 锁定备件 SKU |
| :--- | :--- | :--- | :--- | :--- |
| `Err-01` | MEDIUM | 交流并网过压 | 实测相电压是否超 253V；检查零线；若采样偏差 >5V 换板 | `SP-AC-SAMPL-01` |
| `Err-04` | HIGH | 直流母线过压 (>1050V) | 测 PV 开路电压是否 <1000V；正常仍报则电容老化 | `SP-DC-BUSCAP-04` |
| `Err-07` | CRITICAL | IGBT 过温 (>95℃) | 清灰留 30cm 散热空间；冷机仍 >80℃ 则温感/模块坏 | `SP-IGBT-MOD-07` |
| `Err-12` | HIGH | PV 绝缘阻抗低 (<100kΩ) | 逐路测对地阻值；查屋顶 MC4 防水胶圈；均 >1MΩ 换板 | `SP-ISO-SENS-12` |
| `Err-15` | CRITICAL | 剩余电流(漏电)超限 | 查 PE 接地；断开 PV 仅接电池仍误报则换传感器 | `SP-RCD-SENS-15` |
| `Err-19` | HIGH | BMS 通信中断 | 核对 CAN 线序 (Pin4/Pin5) 与拨码；无效则换通信板 | `SP-BMS-COMM-19` |
| `Err-22` | MEDIUM | 散热风扇堵转/异常 | 断电清异物并查 4-Pin 插头；仍不转则换总成 | `SP-FAN-IP65-22` |
| `Err-26` | LOW | 无线采集棒离线 | 确认 2.4GHz Wi-Fi；重插 10 秒；灯灭则换采集棒 | `SP-WIFI-DONG-26` |
| `Err-31` | CRITICAL | 主继电器自检粘连 | 断电 5 分钟重上电；测 N-PE <15V；仍报则换继电器板 | `SP-AC-RELAY-31` |
| `Err-38` | HIGH | 二级防雷模块脱扣 | 断电查指示窗是否变红及接地排；变红直接插拔替换 | `SP-SPD-TYPE2-38` |
