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


_PERSISTENT_BULB: tinytuya.BulbDevice | None = None
_PERSISTENT_CFG_KEY: tuple[Any, ...] | None = None


def _cfg_key(cfg: dict[str, Any]) -> tuple[Any, ...]:
    return (
        cfg.get("device_id", ""),
        cfg.get("ip", ""),
        cfg.get("local_key", ""),
        float(cfg.get("version", 3.4)),
    )


def close_persistent_bulb() -> None:
    global _PERSISTENT_BULB, _PERSISTENT_CFG_KEY
    if _PERSISTENT_BULB is not None:
        try:
            _PERSISTENT_BULB.close()
        except Exception:
            pass
    _PERSISTENT_BULB = None
    _PERSISTENT_CFG_KEY = None


def make_bulb(cfg: dict[str, Any], persistent: bool = False) -> tinytuya.BulbDevice:
    global _PERSISTENT_BULB, _PERSISTENT_CFG_KEY
    if not cfg.get("ip"):
        raise RuntimeError("IP local não configurado. Clique em 'Escanear LAN'.")
    if not cfg.get("local_key"):
        raise RuntimeError("Local Key não configurada. Insira a chave Tuya na aba LAN.")

    if persistent:
        key = _cfg_key(cfg)
        if _PERSISTENT_BULB is not None and _PERSISTENT_CFG_KEY == key:
            return _PERSISTENT_BULB
        close_persistent_bulb()

    bulb = tinytuya.BulbDevice(
        dev_id=cfg["device_id"],
        address=cfg["ip"],
        local_key=cfg["local_key"],
        version=float(cfg.get("version", 3.4)),
    )
    bulb.set_socketNODELAY(True)
    bulb.set_socketTimeout(3.5)
    bulb.set_socketRetryLimit(2 if persistent else 1)
    if persistent:
        bulb.set_socketPersistent(True)
        _PERSISTENT_BULB = bulb
        _PERSISTENT_CFG_KEY = _cfg_key(cfg)
    return bulb


def _call_with_bulb(persistent: bool, fn: Any) -> dict[str, Any]:
    cfg = load_config()
    if not persistent:
        return fn(make_bulb(cfg, persistent=False))
    had_existing = _PERSISTENT_BULB is not None
    try:
        out = fn(make_bulb(cfg, persistent=True))
        if isinstance(out, dict) and out.get("ok"):
            return out
    except Exception:
        if not had_existing:
            close_persistent_bulb()
            raise
    if not had_existing:
        close_persistent_bulb()
        return out
    # Previously-open socket may have gone stale (bulb dropped idle TCP / sleep-wake).
    close_persistent_bulb()
    return fn(make_bulb(cfg, persistent=True))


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


def cmd_status(persistent: bool = False) -> dict[str, Any]:
    def _run(bulb: tinytuya.BulbDevice) -> dict[str, Any]:
        raw: dict[str, Any] = {}
        dps: dict[str, Any] = {}
        for _ in range(3):
            raw = bulb.status()
            if "Error" in raw:
                return {"ok": False, "error": raw.get("Error"), "raw": raw}
            dps = raw.get("dps", {}) if isinstance(raw, dict) else {}
            if ("20" in dps or "1" in dps) and "21" in dps:
                break
        if ("20" not in dps and "1" not in dps) or "21" not in dps:
            return {"ok": False, "error": "Status incompleto da lâmpada", "raw": raw}
        return {
            "ok": True,
            "dps": dps,
            "power": bool(dps.get("20", dps.get("1", True))),
            "mode": dps.get("21", "white"),
            "brightness": int(dps.get("22", 1000)),
            "colour_temp": int(dps.get("23", 500)),
            "colour_data": dps.get("24", ""),
        }
    return _call_with_bulb(persistent, _run)


def cmd_power(state: str, persistent: bool = False) -> dict[str, Any]:
    on = state.lower() in ("1", "true", "on", "yes")
    def _run(bulb: tinytuya.BulbDevice) -> dict[str, Any]:
        res = bulb.turn_on() if on else bulb.turn_off()
        return {"ok": "Error" not in res, "result": res}
    return _call_with_bulb(persistent, _run)


def cmd_white(brightness_pct: float, temp_pct: float, persistent: bool = False) -> dict[str, Any]:
    b = max(1, min(100, int(round(brightness_pct))))
    t = max(0, min(100, int(round(temp_pct))))
    b_dps = max(10, min(1000, b * 10))
    t_dps = max(0, min(1000, t * 10))
    def _run(bulb: tinytuya.BulbDevice) -> dict[str, Any]:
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
    return _call_with_bulb(persistent, _run)


def cmd_hsv(
    h_deg: float,
    s_pct: float,
    v_pct: float,
    power_on: bool = False,
    guard_colour: bool = False,
    persistent: bool = False,
) -> dict[str, Any]:
    h = max(0, min(360, int(round(h_deg)))) % 360
    s = max(0, min(1000, int(round((s_pct / 100.0) * 1000))))
    v = max(10, min(1000, int(round((v_pct / 100.0) * 1000))))
    hsv_hex = f"{h:04x}{s:04x}{v:04x}"

    def _run(bulb: tinytuya.BulbDevice) -> dict[str, Any]:
        if guard_colour:
            raw: dict[str, Any] = {}
            dps: dict[str, Any] = {}
            for _ in range(3):
                raw = bulb.status()
                if "Error" in raw:
                    return {"ok": False, "error": raw.get("Error"), "raw": raw}
                dps = raw.get("dps", {}) if isinstance(raw, dict) else {}
                # On a persistent socket, Tuya can emit a partial async push frame
                # containing only the changed DP (e.g. {"24": "..."}). Re-query until
                # power (20/1) and mode (21) are actually present.
                if ("20" in dps or "1" in dps) and "21" in dps:
                    break
            has_power = ("20" in dps) or ("1" in dps)
            has_mode = "21" in dps
            if not has_power or not has_mode:
                return {"ok": False, "error": "Status incompleto da lâmpada", "raw": raw}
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
        payload: dict[str, Any] = {"21": "colour", "24": hsv_hex}
        if power_on:
            payload["20"] = True
        res = bulb.set_multiple_values(payload)
        return {"ok": "Error" not in res, "hsv": hsv_hex, "hue": h, "result": res}

    return _call_with_bulb(persistent, _run)


def cmd_colour(r: int, g: int, b: int, brightness_pct: float | None = None, persistent: bool = False) -> dict[str, Any]:
    if brightness_pct is not None:
        scale = max(0.05, min(1.0, brightness_pct / 100.0))
        r = max(0, min(255, int(round(r * scale))))
        g = max(0, min(255, int(round(g * scale))))
        b = max(0, min(255, int(round(b * scale))))
    def _run(bulb: tinytuya.BulbDevice) -> dict[str, Any]:
        res = bulb.set_colour(r, g, b)
        return {"ok": "Error" not in res, "result": res}
    return _call_with_bulb(persistent, _run)


def dispatch(argv: list[str], persistent: bool = False) -> dict[str, Any]:
    if not argv:
        return {"ok": False, "error": "Comando vazio"}
    cmd = argv[0]
    if cmd == "config_get":
        return {"ok": True, "config": load_config()}
    if cmd == "config_set":
        payload = json.loads(argv[1])
        cfg = load_config()
        cfg.update(payload)
        save_config(cfg)
        close_persistent_bulb()
        return {"ok": True, "config": cfg}
    if cmd == "scan":
        close_persistent_bulb()
        return cmd_scan()
    if cmd == "status":
        return cmd_status(persistent=persistent)
    if cmd == "power":
        return cmd_power(argv[1], persistent=persistent)
    if cmd == "white":
        return cmd_white(float(argv[1]), float(argv[2]), persistent=persistent)
    if cmd == "hsv":
        extra = [a.lower() for a in argv[4:]]
        guard_colour = "--if-colour" in extra or "if_colour" in extra
        ensure_on = any(a in ("1", "true", "on", "yes") for a in extra if a not in ("--if-colour", "if_colour"))
        return cmd_hsv(float(argv[1]), float(argv[2]), float(argv[3]), ensure_on, guard_colour, persistent=persistent)
    if cmd == "colour":
        bp = float(argv[4]) if len(argv) > 4 else None
        return cmd_colour(int(argv[1]), int(argv[2]), int(argv[3]), bp, persistent=persistent)
    return {"ok": False, "error": f"Comando desconhecido: {cmd}"}


def serve_loop() -> int:
    real_stdout = sys.stdout
    try:
        for line in sys.stdin:
            raw = line.strip()
            if not raw:
                continue
            try:
                req = json.loads(raw)
                args = [str(a) for a in req.get("args", [])]
                with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                    out = dispatch(args, persistent=True)
            except Exception as exc:
                out = {"ok": False, "error": str(exc)}
            real_stdout.write(json.dumps(out) + "\n")
            real_stdout.flush()
    finally:
        close_persistent_bulb()
    return 0


def main() -> int:
    if len(sys.argv) < 2:
        print(json.dumps({"ok": False, "error": "Uso: bulb_bridge.py <cmd> ..."}))
        return 1

    if sys.argv[1] == "serve":
        return serve_loop()

    try:
        out = dispatch(sys.argv[1:], persistent=False)
    except Exception as exc:
        out = {"ok": False, "error": str(exc)}

    print(json.dumps(out))
    return 0 if out.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
