# Smart IOT

Controlador nativo para **macOS** (SwiftUI + Metal + Glassmorphism) para lâmpadas e dispositivos IoT Tuya/Elgin **100% na rede local (LAN)** — sem dependência de iCloud ou nuvem em tempo de execução.

---

## Arquitetura

- **Interface & Design System (`Sources/SmartIOT/Design/GlassComponents.swift`, `Sources/SmartIOT/Views/ContentView.swift`):**
  - Painéis translúcidos (`BinauralGlassPanel`) com `NSVisualEffectView` e bordas especulares.
  - **Roda RGB (`HSVColorWheel`):** padronizada ao layout e mapeamento angular do aplicativo Android (Smart Life / Tuya):
    - **Orientação Angular:** `0°` às 3 horas (Vermelho) com progressão **anti-horária** (`60°` Amarelo, `120°` Verde, `180°` Ciano, `240°` Azul, `270°` Roxo às 6h, `300°` Magenta).
    - **Interação Circular Exclusiva (Desktop):** o gesto de clique/arraste (`DragGesture(minimumDistance: 0)`) calcula apenas o ângulo (`atan2(-dy, dx)`) e move o seletor sobre a circunferência média do anel (`knobY = radius - sin(angle) * trackRadius`), sem alterar a saturação.
    - **Escala de Branco / Saturação:** controlada exclusivamente pelo slider deslizante **SATURAÇÃO (`0%–100%`)**, mantendo o anel RGB sempre puro e vibrante (sem gradiente radial esbranquiçado) e o miolo escuro com leitura de cor e `Hue°`.
- **Controlador LAN & Pipeline em Tempo Real (`Sources/SmartIOT/Services/BulbController.swift`):**
  - **Envio Imediato & Contínuo:** `scheduleDebouncedCommit()` dispara `commitCurrentState()` imediatamente no clique (`onChanged`) e mantém atualizações contínuas enquanto o cursor é segurado e movido.
  - **Ciclo Auto Hue (`+1° / 70s`):** botão dedicado (`AutoHueToggleButton`) no painel principal e no widget da barra de menu que avança automaticamente o **Hue** em `+1°` a cada `70s` (`0°–359°`, ciclo completo de `7h`), preservando saturação e brilho, com barra de progresso, contagem regressiva em tempo real e ativação atômica da lâmpada (`DPS 20 + 21 + 24`) via LAN.
  - **Fila Coalescente (`runBridgeAsync` / `pendingBridgeArgs`):** um único `bridgeWorkerTask` envia os pacotes Tuya pela LAN sequencialmente; eventos intermediários durante um envio em andamento sobrescrevem apenas `pendingBridgeArgs`, garantindo latência mínima sem acúmulo de subprocessos Python.
- **Motor Visual Metal (`Sources/SmartIOT/Shader/SoftAuroraView.swift`, `Sources/SmartIOT/Resources/Shaders/*.metal`):**
  - 37 shaders em Metal (`MTKView` até 60 FPS) reativos à cor RGB, saturação, temperatura Kelvin, brilho e estado On/Off, com throttling automático quando a janela está inativa.
- **Bridge Local (`Backend/bulb_bridge.py`):**
  - Comunicação direta Tuya v3.4/v3.5 via `TinyTuya` (`status`, `hsv`, `white`, `scan`, `config_get`, `config_set`).
  - Controle completo de **Cor** (`DPS 24` — `HHHHSSSSVVVV`), **Branco** (`2700K–6500K` + intensidade `1%–100%`), **Cenas** e **Perfis Salvos** com persistência local.
- **Menu Bar & Ciclo de Vida (`Sources/SmartIOT/SmartIOTApp.swift`):**
  - Widget na barra de menu com Glassmorphism + Metal para energia e cenas rápidas.
  - Guard de execução em `/Applications` e encerramento limpo de processos filhos (`terminateAllBackgroundWork`).

---

## Build, Empacotamento e Deploy

```bash
# 1. Ambiente Python do bridge LAN
python3 -m venv Backend/.venv
Backend/.venv/bin/pip install tinytuya tuya-device-sharing-sdk qrcode pillow

# 2. Compilar binário release
swift build -c release

# 3. Empacotar bundle macOS
APP_NAME="Smart IOT" BUNDLE_ID="com.mateuscelestino.smartiot" Scripts/package_app.sh release
```

---

## Estrutura de Pastas

```text
Sources/SmartIOT/
├── Design/GlassComponents.swift   # HSVColorWheel, BinauralSlider, BinauralGlassPanel
├── Services/BulbController.swift    # Estado, fila coalescente LAN, perfis e bridge Python
├── Shader/SoftAuroraView.swift      # Renderer Metal (MTKView)
├── Resources/Shaders/*.metal        # Biblioteca de 37 shaders Metal
├── Views/ContentView.swift          # UI principal (Branco, Cor, Cenas, Perfis, LAN)
└── SmartIOTApp.swift                # Entry point macOS + Menu Bar widget
Backend/
└── bulb_bridge.py                   # Bridge LAN TinyTuya
Scripts/
├── compile_and_run.sh               # Build, kill, package e relaunch
└── package_app.sh                   # Empacotamento .app e assinatura
```
