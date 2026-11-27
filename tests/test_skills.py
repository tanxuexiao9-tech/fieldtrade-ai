import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FAULT_SCRIPT = os.path.join(ROOT, "skills", "fieldtrade-fault-diagnoser", "scripts", "lookup_fault.py")
CUSTOMS_SCRIPT = os.path.join(ROOT, "skills", "fieldtrade-customs-packager", "scripts", "build_invoice.py")


class TestFieldTradeSkills(unittest.TestCase):
    def test_fault_lookup_err19(self):
        proc = subprocess.run(
            [sys.executable, FAULT_SCRIPT, "--action", "query", "--model", "SunFlow-10K-HYB", "--fault", "Err-19"],
            capture_output=True, text=True, check=True,
        )
        data = json.loads(proc.stdout)
        self.assertTrue(data["found"])
        self.assertEqual(data["recommended_sku"], "SP-BMS-COMM-19")

    def test_customs_packager_lithium_alert_and_pdf(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            proc = subprocess.run(
                [
                    sys.executable, CUSTOMS_SCRIPT,
                    "--sku", "SP-BMS-COMM-19", "--dest", "EU",
                    "--incoterm", "DDP", "--customer", "Iberia Sun Energy SL",
                    "--out-dir", tmpdir,
                ],
                capture_output=True, text=True, check=True,
            )
            data = json.loads(proc.stdout)
            self.assertEqual(data["hs_code"], "8537.1098")
            self.assertTrue(data["contains_battery"])
            self.assertIn("UN38.3", data["tbt_requirements"])
            self.assertTrue(os.path.exists(data["invoice_file"]))


if __name__ == "__main__":
    unittest.main()
