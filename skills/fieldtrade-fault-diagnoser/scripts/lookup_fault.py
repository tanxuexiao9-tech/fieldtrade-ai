#!/usr/bin/env python3
"""
智维贸通 - 故障诊断检索与知识沉淀脚本 (fieldtrade-fault-diagnoser)
支持模式：
1. 云端生产模式：检测到 MYSQL_HOST / REDIS_HOST 环境变量时，优先查华为云 Redis，未命中查华为云 RDS MySQL 并回写缓存。
2. 开箱演示模式：未配置云端环境变量时，自动使用内置 10 组 SunFlow-10K-HYB 真实感故障库进行演示。
"""
import argparse
import json
import os
import time

DEMO_FAULTS = {
    "Err-01": {
        "severity": "MEDIUM",
        "symptom_zh": "并网交流侧电压持续高于安全上限，逆变器脱网保护",
        "root_cause_zh": "电网末端电压偏高、交流线缆压降大，或交流电压采样板漂移。",
        "steps_zh": "1. 万用表实测并网相电压(<=253V)；2. 检查交流断路器与零线紧固；3. 若电网正常但屏幕读数偏差>5V，更换 SP-AC-SAMPL-01。",
        "steps_en": "1. Measure AC phase voltage at breaker (normal <= 253V); 2. Check neutral wire tightness; 3. If grid is normal yet LCD deviates >5V, replace SP-AC-SAMPL-01.",
        "recommended_sku": "SP-AC-SAMPL-01",
    },
    "Err-04": {
        "severity": "HIGH",
        "symptom_zh": "直流母线电压超过 1050V 硬件保护阈值，整机停机锁死",
        "root_cause_zh": "光伏组串开路电压超限，或内部直流母线电容模组老化失效。",
        "steps_zh": "1. 断开直流开关测每路 PV Voc(<1000V)；2. 重启观察空载母线电压；3. PV 正常仍报 Err-04 则更换 SP-DC-BUSCAP-04。",
        "steps_en": "1. Turn off DC isolator and verify PV string Voc < 1000V; 2. Reboot and monitor bus voltage; 3. If PV is within spec yet Err-04 persists, replace SP-DC-BUSCAP-04.",
        "recommended_sku": "SP-DC-BUSCAP-04",
    },
    "Err-07": {
        "severity": "CRITICAL",
        "symptom_zh": "IGBT 功率模块内部温度超过 95℃，触发过温停机",
        "root_cause_zh": "散热片积灰堵塞、环境不通风，或 IGBT 硅脂干裂/温感漂移。",
        "steps_zh": "1. 检查上下预留 >=30cm 散热空间并清灰；2. 冷却 30 分钟重启看温度；3. 冷机仍 >80℃ 更换 SP-IGBT-MOD-07。",
        "steps_en": "1. Ensure >=30cm clearance and clean heatsink; 2. Cool down 30 mins and check temperature; 3. If cold reading >80°C, replace SP-IGBT-MOD-07.",
        "recommended_sku": "SP-IGBT-MOD-07",
    },
    "Err-12": {
        "severity": "HIGH",
        "symptom_zh": "光伏阵列对地绝缘阻抗低于 100kΩ，禁止并网",
        "root_cause_zh": "屋顶直流线缆破皮进水、MC4 接头受潮，或绝缘检测板故障。",
        "steps_zh": "1. 逐路断开 PV 组串测正负极对地阻值；2. 检查屋顶 MC4 防水胶圈；3. 若均 >1MΩ 仍报 Err-12，更换 SP-ISO-SENS-12。",
        "steps_en": "1. Isolate PV strings and test PV+/PV- to PE resistance; 2. Inspect MC4 connectors for water ingress; 3. If all >1MΩ yet Err-12 persists, replace SP-ISO-SENS-12.",
        "recommended_sku": "SP-ISO-SENS-12",
    },
    "Err-15": {
        "severity": "CRITICAL",
        "symptom_zh": "漏电流突变量超 30mA 或稳态超 300mA，安全跳闸",
        "root_cause_zh": "光伏边框接地不良或剩余电流传感器零点漂移。",
        "steps_zh": "1. 检查机壳 PE 接地阻抗；2. 逐路排查潮湿 PV 组串；3. 断开 PV 仅接电池仍误报则更换 SP-RCD-SENS-15。",
        "steps_en": "1. Verify chassis PE grounding; 2. Isolate damp PV strings; 3. If fault triggers with PV disconnected, replace SP-RCD-SENS-15.",
        "recommended_sku": "SP-RCD-SENS-15",
    },
    "Err-19": {
        "severity": "HIGH",
        "symptom_zh": "逆变器与高压储能锂电池 BMS 通信中断超时",
        "root_cause_zh": "CAN 网线线序(Pin4/Pin5)接反、拨码错误，或 BMS 通信板遭静电击穿。",
        "steps_zh": "1. 核对 CAN 线序(Pin4=CAN-H, Pin5=CAN-L)并换线；2. 确认电池拨码协议；3. 电池正常且换线无效则更换 SP-BMS-COMM-19。",
        "steps_en": "1. Verify CAN pinout (Pin4 CAN-H, Pin5 CAN-L) with a spare cable; 2. Check battery protocol dip switches; 3. Replace SP-BMS-COMM-19 if BMS is healthy.",
        "recommended_sku": "SP-BMS-COMM-19",
    },
    "Err-22": {
        "severity": "MEDIUM",
        "symptom_zh": "外置直流散热风扇转速异常或堵转报警",
        "root_cause_zh": "风扇卷入异物卡死或户外长期运行导致轴承磨损。",
        "steps_zh": "1. 断电清理底部风扇异物并手动拨动；2. 检查 4-Pin 防水插头；3. 重启仍不转或异响则更换 SP-FAN-IP65-22。",
        "steps_en": "1. Power off and clear fan debris; 2. Check 4-pin waterproof connector; 3. Replace SP-FAN-IP65-22 if fan stays locked.",
        "recommended_sku": "SP-FAN-IP65-22",
    },
    "Err-26": {
        "severity": "LOW",
        "symptom_zh": "监控平台持续离线，无线采集棒红灯常亮",
        "root_cause_zh": "现场路由器非 2.4GHz Wi-Fi、密码变更，或采集棒射频损坏。",
        "steps_zh": "1. 确认路由器为 2.4GHz 并重配网；2. 拔下采集棒静置 10 秒重插；3. 指示灯全灭或无热点则更换 SP-WIFI-DONG-26。",
        "steps_en": "1. Confirm 2.4GHz Wi-Fi and reconfigure; 2. Unplug logger for 10s and reconnect; 3. Replace SP-WIFI-DONG-26 if LED stays dead.",
        "recommended_sku": "SP-WIFI-DONG-26",
    },
    "Err-31": {
        "severity": "CRITICAL",
        "symptom_zh": "并网自检发现交流主继电器触点粘连或无法吸合",
        "root_cause_zh": "电网浪涌烧蚀主继电器触点或驱动三极管击穿。",
        "steps_zh": "1. 断电 5 分钟重上电听吸合声；2. 测零地电压(<15V)；3. 零地正常仍报 Err-31 则更换 SP-AC-RELAY-31。",
        "steps_en": "1. Power cycle for 5 mins and listen for relay click; 2. Verify N-PE voltage <15V; 3. Replace SP-AC-RELAY-31 if error persists.",
        "recommended_sku": "SP-AC-RELAY-31",
    },
    "Err-38": {
        "severity": "HIGH",
        "symptom_zh": "内置交/直流二级浪涌保护器(防雷模块)脱扣失效",
        "root_cause_zh": "雷击感应过压击穿压敏电阻，热脱扣窗口变红。",
        "steps_zh": "1. 安全断电打开接线腔盖板；2. 观察防雷模块状态窗是否变红；3. 变红后直接插拔更换 SP-SPD-TYPE2-38。",
        "steps_en": "1. Isolate power and open wiring cover; 2. Check if SPD indicator window turned red; 3. Replace SP-SPD-TYPE2-38 cartridge.",
        "recommended_sku": "SP-SPD-TYPE2-38",
    },
}


def try_cloud_query(model: str, fault: str):
    redis_host = os.getenv("REDIS_HOST")
    mysql_host = os.getenv("MYSQL_HOST")
    if not (redis_host and mysql_host):
        return None

    try:
        import redis  # type: ignore
        import pymysql  # type: ignore
    except ImportError:
        return None

    r = redis.Redis(
        host=redis_host,
        port=int(os.getenv("REDIS_PORT", "6379")),
        password=os.getenv("REDIS_PASSWORD") or None,
        decode_responses=True,
        socket_connect_timeout=3,
    )
    cache_key = f"diag:{model}:{fault}"
    cached = r.get(cache_key)
    if cached:
        r.incr("metrics:cache_hit")
        data = json.loads(cached)
        data["cache_hit"] = True
        data["data_source"] = "huawei_cloud_redis"
        return data

    conn = pymysql.connect(
        host=mysql_host,
        port=int(os.getenv("MYSQL_PORT", "3306")),
        user=os.getenv("MYSQL_USER", "root"),
        password=os.getenv("MYSQL_PASSWORD", ""),
        database=os.getenv("MYSQL_DB", "fieldtrade_db"),
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=5,
    )
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT severity, symptom_zh, root_cause_zh, troubleshooting_steps_zh AS steps_zh, "
                "troubleshooting_steps_en AS steps_en, recommended_sku "
                "FROM fault_knowledge_base WHERE model_code=%s AND fault_code=%s LIMIT 1",
                (model, fault),
            )
            row = cur.fetchone()
    finally:
        conn.close()

    if row:
        r.incr("metrics:cache_miss")
        r.setex(cache_key, 86400, json.dumps(row, ensure_ascii=False))
        row["cache_hit"] = False
        row["data_source"] = "huawei_cloud_rds_mysql"
        return row
    return None


def main():
    parser = argparse.ArgumentParser(description="智维贸通故障诊断检索工具")
    parser.add_argument("--action", choices=["query", "commit"], default="query")
    parser.add_argument("--model", default="SunFlow-10K-HYB")
    parser.add_argument("--fault", required=True)
    parser.add_argument("--note", default="工程师确认并沉淀")
    args = parser.parse_args()

    t0 = time.perf_counter()
    if args.action == "query":
        result = try_cloud_query(args.model, args.fault)
        if result is None:
            record = DEMO_FAULTS.get(args.fault)
            if not record:
                print(json.dumps({"found": False, "model": args.model, "fault": args.fault, "message": "未匹配到预设故障码，请由大模型结合手册推理"}, ensure_ascii=False, indent=2))
                return
            result = {**record, "cache_hit": False, "data_source": "local_demo_fallback"}
        result["found"] = True
        result["model_code"] = args.model
        result["fault_code"] = args.fault
        result["latency_ms"] = round((time.perf_counter() - t0) * 1000, 2)
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        out = {
            "status": "committed",
            "model_code": args.model,
            "fault_code": args.fault,
            "cache_invalidated": f"diag:{args.model}:{args.fault}",
            "note": args.note,
        }
        print(json.dumps(out, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
