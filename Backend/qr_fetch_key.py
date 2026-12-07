#!/usr/bin/env python3
"""Fetch Tuya local_key via official Device Sharing QR login (no iot.tuya.com needed)."""

from __future__ import annotations

import json
import subprocess
import sys
import time
import warnings
from pathlib import Path

warnings.filterwarnings("ignore")

import qrcode
from tuya_sharing import LoginControl, Manager, SharingTokenListener

CLIENT_ID = "HA_3y9q4ak7g4ephrvke"
SCHEMA = "haauthorize"
USER_CODE = "Bad5C4w"
TARGET_ID = "eb319ab41dba9fc4a39b00"
CONFIG_PATH = Path.home() / "Library" / "Application Support" / "ElginAurora" / "config.json"
QR_PATH = Path("/Users/mcp/.gemini/antigravity/brain/b8e38657-b775-4c45-9cba-4116fa13b946/scratch/tuya_qr.png")


class NoopListener(SharingTokenListener):
    def update_token(self, token_info):
        pass


def main() -> int:
    lc = LoginControl()
    qr_res = lc.qr_code(CLIENT_ID, SCHEMA, USER_CODE)
    if not qr_res.get("success"):
        print(json.dumps({"ok": False, "error": qr_res}))
        return 1

    token = qr_res["result"]["qrcode"]
    uri = f"tuyaSmart--qrLogin?token={token}"
    img = qrcode.make(uri)
    QR_PATH.parent.mkdir(parents=True, exist_ok=True)
    img.save(QR_PATH)
    subprocess.run(["open", str(QR_PATH)], check=False)
    print(f"QR_READY:{QR_PATH}", flush=True)

    for _ in range(60):
        ok, info = lc.login_result(token, CLIENT_ID, USER_CODE)
        if ok:
            mgr = Manager(
                client_id=CLIENT_ID,
                user_code=USER_CODE,
                terminal_id=info.get("terminal_id", ""),
                end_point=info.get("endpoint", ""),
                token_response=info,
                listener=NoopListener(),
            )
            mgr.update_device_cache()
            found_key = ""
            found_id = TARGET_ID
            devices_out = []
            for dev_id, dev in mgr.device_map.items():
                devices_out.append({"id": dev_id, "name": dev.name, "local_key": dev.local_key})
                if dev_id == TARGET_ID or (not found_key and ("t80" in dev.name.lower() or "bulb" in dev.name.lower())):
                    found_key = dev.local_key
                    found_id = dev_id

            if found_key and CONFIG_PATH.exists():
                cfg = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
                cfg["device_id"] = found_id
                cfg["local_key"] = found_key
                CONFIG_PATH.write_text(json.dumps(cfg, indent=2), encoding="utf-8")

            print(json.dumps({"ok": True, "local_key": found_key, "devices": devices_out}), flush=True)
            return 0
        time.sleep(2)

    print(json.dumps({"ok": False, "error": "Timeout aguardando leitura do QR Code"}), flush=True)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
