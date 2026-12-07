# Smart IOT

Controlador nativo para **macOS** (Swift + Metal + Glassmorphism) para dispositivos IoT Tuya/Elgin **100% na rede local (LAN)** — sem dependência de iCloud ou Apple Services.

## Recursos
- **Shader `SoftAurora` em Metal (`MTKView` 60 FPS):** fundo reativo em tempo real à cor RGB, saturação, temperatura Kelvin, brilho e estado On/Off da lâmpada, com parallax no cursor.
- **Glassmorphism:** painéis translúcidos via `NSVisualEffectView` + bordas especulares.
- **Controle completo Tuya v3.5 LAN (`TinyTuya`):**
  - **Cor:** Roda HSV com leitura de `Hue°`, slider de **Saturação (`0%–100%`)** e slider de **Brilho (`1%–100%`)** via `DPS 24` (`HHHHSSSSVVVV`).
  - **Branco:** Temperatura Kelvin (`2700K–6500K`) + Intensidade (`1%–100%`).
  - **Cenas:** Aurora, Foco 6500K, Relax 2700K, Cyber Magenta, Esmeralda e Sunset.
  - **Menu Bar:** atalho rápido de energia e cenas direto na barra do macOS.

## Build & Execução
```bash
python3 -m venv Backend/.venv
Backend/.venv/bin/pip install tinytuya tuya-device-sharing-sdk qrcode pillow
APP_NAME="Smart IOT" BUNDLE_ID="com.mateuscelestino.smartiot" Scripts/package_app.sh release
```
