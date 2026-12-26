#!/usr/bin/env python3
"""Local LAN bridge for Elgin T80 Smart Bulb (Tuya protocol) via TinyTuya."""

from __future__ import annotations

import contextlib
import io
import json
import sys
import warnings
from pathlib import Path
from typing import Any

warnings.filterwarnings("ignore")

import tinytuya

DEFAULT_DEVICE_ID = "ebbcd9e6215c539a4ddsee"
DEFAULT_MAC = "bc:35:1e:a2:83:8e"
CONFIG_DIR = Path.home() / "Library" / "Application Support" / "SmartIOT"
CONFIG_PATH = CONFIG_DIR / "config.json"


def load_config() -> dict[str, Any]:
    defaults = {
        "device_id": DEFAULT_DEVICE_ID,
        "mac": DEFAULT_MAC,
        "ip": "",
        "local_key": "",
        "version": 3.4,
        "name": "T80 Smart bulb",
    }
    if CONFIG_PATH.exists():
        try:
            stored = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
            defaults.update({k: v for k, v in stored.items() if v is not None})
        except Exception:
            pass
    return defaults


def save_config(cfg: dict[str, Any]) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    CONFIG_PATH.write_text(json.dumps(cfg, indent=2), encoding="utf-8")


def make_bulb(cfg: dict[str, Any]) -> tinytuya.BulbDevice:
    if not cfg.get("ip"):
        raise RuntimeError("IP local não configurado. Clique em 'Escanear LAN'.")
    if not cfg.get("local_key"):
        raise RuntimeError("Local Key não configurada. Insira a chave Tuya na aba LAN.")

    bulb = tinytuya.BulbDevice(
        dev_id=cfg["device_id"],
        address=cfg["ip"],
        local_key=cfg["local_key"],
        version=float(cfg.get("version", 3.4)),
    )
    bulb.set_socketTimeout(3.0)
    bulb.set_socketRetryLimit(2)
    return bulb


def cmd_scan() -> dict[str, Any]:
    cfg = load_config()
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        devices = tinytuya.deviceScan(verbose=False, maxretry=2)
    matched: list[dict[str, Any]] = []
    for ip, info in devices.items():
        dev_id = info.get("gwId", "")
        mac = (info.get("mac") or "").lower()
        ver = info.get("version", "3.4")
        entry = {"ip": ip, "device_id": dev_id, "mac": mac, "version": ver}
        matched.append(entry)
        if dev_id == cfg["device_id"] or mac == cfg["mac"].lower():
            cfg["ip"] = ip
            try:
                cfg["version"] = float(ver)
            except Exception:
                pass
            save_config(cfg)
            return {"ok": True, "found": True, "matched": entry, "config": cfg, "all": matched}

    return {"ok": True, "found": False, "config": cfg, "all": matched}


def cmd_status() -> dict[str, Any]:
    cfg = load_config()
    bulb = make_bulb(cfg)
    raw = bulb.status()
    if "Error" in raw:
        return {"ok": False, "error": raw.get("Error"), "raw": raw}
    dps = raw.get("dps", {})
    return {
        "ok": True,
        "dps": dps,
        "power": bool(dps.get("20", dps.get("1", True))),
        "mode": dps.get("21", "white"),
        "brightness": int(dps.get("22", 1000)),
        "colour_temp": int(dps.get("23", 500)),
        "colour_data": dps.get("24", ""),
    }


def cmd_power(state: str) -> dict[str, Any]:
    cfg = load_config()
    bulb = make_bulb(cfg)
    on = state.lower() in ("1", "true", "on", "yes")
    res = bulb.turn_on() if on else bulb.turn_off()
    return {"ok": "Error" not in res, "result": res}


def cmd_white(brightness_pct: float, temp_pct: float) -> dict[str, Any]:
    cfg = load_config()
    bulb = make_bulb(cfg)
    b = max(1, min(100, int(round(brightness_pct))))
    t = max(0, min(100, int(round(temp_pct))))
    b_dps = max(10, min(1000, b * 10))
    t_dps = max(0, min(1000, t * 10))
    res = bulb.set_multiple_values({
        "20": True,
        "21": "white",
        "22": b_dps,
        "23": t_dps,
    })
    return {
        "ok": "Error" not in res,
        "mode": "white",
        "brightness": b_dps,
        "colour_temp": t_dps,
        "result": res,
    }


def cmd_hsv(
    h_deg: float,
    s_pct: float,
    v_pct: float,
    power_on: bool = False,
    guard_colour: bool = False,
) -> dict[str, Any]:
    cfg = load_config()
    bulb = make_bulb(cfg)
    if guard_colour:
        raw = bulb.status()
        if "Error" in raw:
            return {"ok": False, "error": raw.get("Error"), "raw": raw}
        dps = raw.get("dps", {})
        is_on = bool(dps.get("20", dps.get("1", False)))
        current_mode = str(dps.get("21", ""))
        if not is_on or current_mode != "colour":
            return {
                "ok": True,
                "skipped": True,
                "reason": "powered_off" if not is_on else "mode_changed",
                "power": is_on,
                "mode": current_mode,
                "brightness": int(dps.get("22", 1000)),
                "colour_temp": int(dps.get("23", 0)),
                "colour_data": dps.get("24", ""),
            }
    h = max(0, min(360, int(round(h_deg)))) % 360
    s = max(0, min(1000, int(round((s_pct / 100.0) * 1000))))
    v = max(10, min(1000, int(round((v_pct / 100.0) * 1000))))
    hsv_hex = f"{h:04x}{s:04x}{v:04x}"
    payload: dict[str, Any] = {"21": "colour", "24": hsv_hex}
    if power_on:
        payload["20"] = True
    res = bulb.set_multiple_values(payload)
    return {"ok": "Error" not in res, "hsv": hsv_hex, "hue": h, "result": res}


def cmd_colour(r: int, g: int, b: int, brightness_pct: float | None = None) -> dict[str, Any]:
    cfg = load_config()
    bulb = make_bulb(cfg)
    if brightness_pct is not None:
        scale = max(0.05, min(1.0, brightness_pct / 100.0))
        r = max(0, min(255, int(round(r * scale))))
        g = max(0, min(255, int(round(g * scale))))
        b = max(0, min(255, int(round(b * scale))))
    res = bulb.set_colour(r, g, b)
    return {"ok": "Error" not in res, "result": res}


def main() -> int:
    if len(sys.argv) < 2:
        print(json.dumps({"ok": False, "error": "Uso: bulb_bridge.py <cmd> ..."}))
        return 1

    cmd = sys.argv[1]
    try:
        if cmd == "config_get":
            out = {"ok": True, "config": load_config()}
        elif cmd == "config_set":
            payload = json.loads(sys.argv[2])
            cfg = load_config()
            cfg.update(payload)
            save_config(cfg)
            out = {"ok": True, "config": cfg}
        elif cmd == "scan":
            out = cmd_scan()
        elif cmd == "status":
            out = cmd_status()
        elif cmd == "power":
            out = cmd_power(sys.argv[2])
        elif cmd == "white":
            out = cmd_white(float(sys.argv[2]), float(sys.argv[3]))
        elif cmd == "hsv":
            extra = [a.lower() for a in sys.argv[5:]]
            guard_colour = "--if-colour" in extra or "if_colour" in extra
            ensure_on = any(a in ("1", "true", "on", "yes") for a in extra if a not in ("--if-colour", "if_colour"))
            out = cmd_hsv(float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), ensure_on, guard_colour)
        elif cmd == "colour":
            bp = float(sys.argv[5]) if len(sys.argv) > 5 else None
            out = cmd_colour(int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), bp)
        else:
            out = {"ok": False, "error": f"Comando desconhecido: {cmd}"}
    except Exception as exc:
        out = {"ok": False, "error": str(exc)}

    print(json.dumps(out))
    return 0 if out.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
