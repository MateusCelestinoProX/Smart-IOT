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
- **Navegação por Teclado Estilo Binaural Pro (`Sources/SmartIOT/Services/KeyboardNavigation.swift`):**
  - Controle completo via `NSEvent.addLocalMonitorForEvents` em toda a janela principal e nas 4 sheets (`Shaders`, `Salvar Perfil`, `Perfis`, `LAN`):
    - **`↑ ↓ ← →`**: navega por energia, modos (`Branco / Cor / Cenas` com troca imediata), roda `HSVColorWheel` (`±5°` Hue, `Shift` `±15°`; ou **`±1°` hue-a-hue** em todas as setinhas após pressionar `Enter` no anel, `Shift` `±5°`), arco `WhiteTemperatureArc` (`±5%` Kelvin, `Shift` `±15%`), sliders (`±2%`, `Shift` `±10%`), `Auto Hue`, grade de cenas (2 col), rodapé e todas as sheets (incluindo grade 3 col de shaders com `ScrollViewReader` e linhas de perfis).
    - **`Tab` / `Shift + Tab`**: percurso linear completo na tela ou modal ativa.
    - **`Enter`**: alterna energia/Auto Hue, aplica cena/shader/perfil, confirma formulários/edição inline e abre sheets.
    - **`Esc`**: hierarquia segura (cancela edição inline → limpa busca de shaders → sai da busca → fecha sheet restaurando foco no botão de origem → volta para a barra de modos → limpa anel de foco).
  - Anel visual `.keyboardFocusRing` (`GlassComponents.swift`) + dica contextual no rodapé enquanto o modo teclado está ativo.
- **Menu Bar & Ciclo de Vida (`Sources/SmartIOT/SmartIOTApp.swift`):**
  - Widget na barra de menu com Glassmorphism + Metal para energia e cenas rápidas.
  - Guard de execução em `/Applications` e encerramento limpo de processos filhos (`terminateAllBackgroundWork`).

---

## Atalho Global (macOS / Thor)

- **Atalho:** `Option + S` (`alt+s`)
- **Aplicativo alvo:** `/Applications/Smart IOT.app` (substitui o antigo mapeamento de `SimpleLogin` no Thor)
- **Configuração local do Thor:** `~/Library/Application Support/Thor/apps.json`

```json
{
  "appBundleURL" : "file:\/\/\/Applications\/Smart%20IOT.app",
  "appDisplayName" : "Smart IOT",
  "shortcut" : "alt+s"
}
```

> Após alterar `apps.json` manualmente, reinicie o Thor (`killall Thor && open -a Thor`) para recarregar o registro de teclas globais.

---

## Protocolo da Lâmpada (Elgin T80 / Tuya v3.5)

Comunicação direta em LAN via `TinyTuya` (`Backend/bulb_bridge.py`).

| DPS | Função | Formato / Escala |
| :--- | :--- | :--- |
| `20` | Energia (On/Off) | `bool` |
| `21` | Modo | `"white"` ou `"colour"` |
| `22` | Brilho (modo branco) | `10–1000` (`1%–100%`) |
| `23` | Temperatura de cor | `0–1000` (`2700K–6500K`) |
| `24` | Cor (`colour_data_v2`) | Hex 12 dígitos `HHHHSSSSVVVV` (`H`: `0–359°`, `S`: `0–1000`, `V`: `10–1000`) |
| `25` | Cena nativa (`scene_data_v2`) | Hex fixo (não suporta 360 passos de `1° / 70s`) |

---

## Modo Auto Hue (`+1° / 70s`)

- **Escala:** avança `+1°` no `Hue` (`0° → 359° → 0°`) a cada `70` segundos (ciclo completo de `7h`), preservando saturação e brilho atuais.
- **UI Liquid Glass:** botão dedicado `AutoHueToggleButton` na janela principal (`ContentView.swift`) e em versão compacta no widget da barra de menu (`SmartIOTApp.swift`), com anel arco-íris, leitura `Hue atual → próximo`, contagem regressiva em segundos e barra de progresso.
- **Ativação atômica:** ao ligar com a lâmpada apagada, `BulbController` envia `hsv <h> <s> <v> on` (`DPS 20 + 21 + 24` no mesmo pacote Tuya); a fila coalescente `runBridgeAsync` preserva a flag `"on"` mesmo se outro ajuste `hsv` sobrescrever o comando pendente.
- **Precisão e blindagem macOS:**
  - Timer baseado em relógio de parede (`Date` / `autoHueNextTickDate`), evitando drift acumulado durante o ciclo de `7h`.
  - Proteção contra **App Nap** e **Automatic Termination** via `ProcessInfo.beginActivity(.userInitiatedAllowingIdleSystemSleep)` e `disableAutomaticTermination(...)` enquanto o Auto Hue estiver ativo (liberados ao pausar ou encerrar).
  - Corrida de boot protegida: se o modo for ativado antes de `loadConfigAndSync()` concluir, o sync preserva `mode = .colour`, `isPoweredOn = true` e força envio com `"on"`.
  - Sem credenciais LAN (`IP` / `Local Key`), exibe `"Auto Hue aguardando LAN..."`.
- **Requisito de execução:** o app **precisa permanecer aberto** (em primeiro plano, em segundo plano ou minimizado). Quando a janela fica oculta/minimizada, o Metal (`SoftAuroraView`) pausa a GPU (`view.isPaused = true`) e reduz para `15 FPS` fora de foco **sem pausar o timer do Auto Hue**. Fechar no botão vermelho (`X`) ou pressionar `Cmd+Q` encerra o processo e interrompe o ciclo.

---

## Persistência Local

- **Configuração LAN:** `~/Library/Application Support/SmartIOT/config.json` (`device_id`, `mac`, `ip`, `local_key`, `version`, `name`).
- **Perfis salvos:** `~/Library/Application Support/SmartIOT/profiles.json`.

---

## Build, Empacotamento e Deploy

```bash
# 1. Ambiente Python do bridge LAN
python3 -m venv Backend/.venv
Backend/.venv/bin/pip install tinytuya tuya-device-sharing-sdk qrcode pillow

# 2. Compilar binário release
swift build -c release

# 3. Empacotar bundle macOS
APP_NAME="SmartIOT" SIGNING_MODE=adhoc Scripts/package_app.sh release

# 4. Instalar em /Applications e validar assinatura
rm -rf "/Applications/Smart IOT.app"
cp -R "SmartIOT.app" "/Applications/Smart IOT.app"
codesign --verify --deep --strict "/Applications/Smart IOT.app"
```

---

## Estrutura de Pastas

```text
Sources/SmartIOT/
├── Design/GlassComponents.swift   # HSVColorWheel, BinauralSlider, BinauralGlassPanel
├── Services/BulbController.swift    # Estado, fila coalescente LAN, perfis e bridge Python
├── Services/KeyboardNavigation.swift # Navegação espacial por setinhas, Tab, Enter e Esc (Binaural Pro)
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
