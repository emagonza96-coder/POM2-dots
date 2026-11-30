# POM-2 · Isla de Quickshell — SPEC FINAL (v3)

> **Este documento reemplaza por completo a `SPEC.md` v2 y a `POM2_CORRECCIONES.md`.** Es la única fuente de verdad. Si algo no está aquí, no se implementa.
>
> **Sobre el diseño:** el diseño visual definitivo **no está definido todavía**. Todo lo visual de este documento es un **wireframe temporal**: sirve para fijar estructura, jerarquía y comportamiento, no estética. Se implementa con tokens en `Theme.qml` y componentes sin estilo "cerrado" para poder cambiar el diseño después sin tocar la lógica (§3).
>
> **Sistema:** EndeavourOS · Hyprland 0.54.3 · Quickshell 0.3.0 · fish · Ryzen 7 5700U.
>
> **Marca ⚠️ VERIFICAR:** dato escrito de memoria. Antes de codificar, comprobar contra documentación oficial o prueba real, y anotar el resultado en `docs/VERIFIED.md`. **Prohibido asumir.**

---

## 1. Qué se construye (alcance)

Un **notch táctico biselado** anclado al borde superior de la pantalla (`y=0`, `margins.top = 0`, en layer `Overlay`), fundido con la barra superior de 26 px (con `exclusiveZone: 26`). La barra superior deja libre la zona central para el notch, que alberga en reposo la cabecera integrada de telemetría y se expande fluidamente hacia abajo (panorámico horizontal) para:

1. **Notificaciones** con servidor propio integrado en Quickshell (`NotificationServer`, sin swaync/dunst/mako).
2. **Dashboard modular** (audio, brillo, rendimiento del sistema, medios MPRIS, historial de notificaciones).
3. **Monitor e interacción con Agentes de IA** (Antigravity IDE y Claude Code como agentes primarios; Gemini CLI, Codex, Cursor según hooks): telemetría de lectura/edición/ejecución, confirmación de permisos con análisis de riesgo, cuestionarios interactivos con atajos numéricos, previsualización de diffs y visor de código en vivo.

**No planificado:** daemon externo de notificaciones, backend Rust, sprites, eww, hyprbars, calendario, dictado por voz y widgets duplicados en Waybar.

---

## 2. Reglas inquebrantables

1. **Fail-open.** Si la isla no corre, se cuelga o el socket no existe, los hooks terminan con `exit 0` sin bloquear al agente. La terminal y el IDE continúan sin interrupciones.
2. **Cero consumo en reposo.** En `COMPACT` quieto (340 × 26 px): 0 animaciones continuas, timers de canvas inactivos salvo despliegue. Servicios nativos prioritarios (`Notifications`, `Pipewire`, `UPower`, `Mpris`).
3. **Gestión de foco estricta.** Por defecto `keyboardFocus: None`. Pasa a `OnDemand` de forma explícita en tarjetas interactivas (`EXPANDED_PERMISSION`, `EXPANDED_QUESTION`, `EXPANDED_DIFF_PREVIEW`, `NOTIF_POPUP`) invocando `forceActiveFocus()` para capturar atajos numéricos (1–4), `Return`, `Escape`, `T` y `Space`.
4. **Nunca aprobar sin un clic o tecla explícitos del usuario.** Ninguna regla automática aprueba algo que el usuario no haya aprobado antes expresamente.
5. **Sin daemon de notificaciones aparte.** Quickshell gestiona directamente `org.freedesktop.Notifications`.
6. **Tokens únicos.** Ningún color, tamaño o fuente hardcodeado en componentes: todo sale de `Theme.qml` y `States.qml`.
7. **Un fallo externo nunca rompe la UI.** Si falla un proceso o servicio, el componente muestra `---` y sigue.
8. **Diseño táctico POM-2 y Anti-Slop UI/Code.** Estricto `radius: 0` (chaflanes a 45° solo en las esquinas inferiores exteriores de la carcasa), tipografía legible $\ge 9\,\text{px}$, cero emojis decorativos y cero comentarios separadores redundantes en el código.
9. **Una sola fuente de verdad** para estados, tamaños y prioridades: `island/States.qml` y `services/Fsm.qml`.

---

## 3. Sistema visual POM-2

### 3.1. Principio y Geometría

La carcasa del notch se implementa mediante un polígono táctico biselado de 6 puntos (`QtQuick.Shapes` con `PathLine`):
- Techo plano apoyado en `y=0` (sin borde superior).
- Laterales rectos con borde de 1 px (`Theme.border` o `Theme.separator`).
- Esquinas inferiores biseladas con chaflán a 45° de 10 px.
- Base plana con borde inferior de 1 px.
- Cabecera fija de 26 px (`IslandBar.qml`) con Ojo Entrati y telemetría activa en reposo (340 × 26 px). El contenido de las tarjetas se ancla en `y = 26 + 8`.

### 3.2. Tokens oficiales (`Theme.qml`)

| Token | Valor | Uso |
| :--- | :--- | :--- |
| `bg` | `#08100a` | Fondo base oscuro |
| `surface` | `#0e180f` | Tarjetas internas, botones secundarios |
| `surfaceSubtle` | `#0a140b` | Relleno base de la carcasa del notch |
| `surfaceDark` | `#050b06` | Fondo táctico de cajas de comando y terminal |
| `separator` | `#1e2e1f` | Líneas y bordes en reposo |
| `border` | `#4e9e5a` | Borde activo |
| `accent` | `#6abf74` | Botón primario, valores destacados, telemetría |
| `text` | `#b8d4bc` | Texto principal de alta legibilidad |
| `muted` | `#5a7a5e` | Metadatos y etiquetas secundarias |
| `amber` | `#c8a86a` | Alerta, permisos, cuestionarios |
| `danger` | `#b85c5c` | Comandos destructivos, errores |
| `fontSize` | `11` | Tamaño estándar en píxeles |
| `fontSizeSm` | `9` | Tamaño compacto táctico en píxeles |
| `font` | `JetBrainsMono Nerd Font` | Familia tipográfica monoespaciada |
| `radius` | `0` | Esquinas tácticas rectas |

---

## 4. Arquitectura

### 4.1. Componentes

| Componente | Tecnología | Rol |
| :--- | :--- | :--- |
| Quickshell (isla, barra, servicios) | QML/JS | UI, servidor de notificaciones, socket, FSM |
| `pom2-hook` | Python 3 (stdlib) | Lo ejecutan los agentes. Normaliza, **enriquece** (diff, riesgo, resumen) y envía por socket |
| `pom2-hook-install` | Python 3 (stdlib) | Instala/desinstala hooks con backup y diff |
| `pom2-helper` (opcional) | Python 3 | Solo si algo no cabe en QML (chat con API, etc.) |

**No hay backend Rust.** El hook corre con acceso al disco y al `cwd`, así que ahí se calculan diff, riesgo y resumen. QML solo **renderiza** campos ya calculados.

### 4.2. Estructura de archivos

```text
~/.config/quickshell/
├── qmldir                    # singletons: Theme, States, Notifs, AgentBridge, Fsm, Catalog, SysStats
├── shell.qml                 # punto de entrada (minúscula)
├── Theme.qml                 # pragma Singleton: tokens §3
├── bar/        Clock Weather Workspace Battery Volume Network NotifIndicator
├── island/
│   ├── States.qml            # singleton: tamaños, bordes, prioridades de cada estado
│   ├── Island.qml            # PanelWindow + máscara + resorte
│   ├── Eye.qml               # glifo + color por estado (Companion.qml es futuro)
│   ├── NotifPopup.qml  PermissionCard.qml  QuestionCard.qml
│   ├── ActivitySplit.qml  SummaryCard.qml  DiffView.qml
│   ├── Dashboard.qml
│   └── tabs/ DashTab PerfTab MediaTab NotifsTab SettingsTab
├── components/               # Ring SegBar Pill SessionTabs Button
└── services/                 # Notifs AgentBridge Fsm Catalog SysStats

~/.local/bin/ pom2-hook  pom2-hook-install
$XDG_RUNTIME_DIR/pom2.sock        # modo 0600 (socket del bridge)
$XDG_STATE_HOME/pom2/notifs.json  # historial persistente de notificaciones
```

### 4.3. Flujo general

```text
[Agente CLI] ──hook(stdin)──► pom2-hook ──► normaliza + enriquece
                                   │
                         $XDG_RUNTIME_DIR/pom2.sock
                                   ▼
                        AgentBridge.qml (SocketServer)
                          ├─ informativo → "OK\n" y cierra (ticker)
                          └─ bloqueante → RETIENE el socket (mapa request_id → socket)
                                   ▼
                              Fsm.qml (arbitraje) → Island (tarjeta)
                                   ▼ decisión del usuario
                        AgentBridge escribe JSON de decisión y cierra
                                   ▼
                        pom2-hook traduce al formato del agente → STDOUT → exit 0
```

---

## 5. Protocolo del puente de agentes

### 5.1. Hook (`pom2-hook`) — implementación de referencia

El camino bloqueante **no** usa `socat` con EOF (cierra la escritura y `socat` espera solo 0,5 s la respuesta: los permisos tardíos se perderían). Se usa Python, sin cerrar la mitad de escritura y sin timeout propio en la espera.

```python
#!/usr/bin/env python3
import os, sys, json, socket

if os.environ.get("POM2_CHAT") == "1":        # subprocesos del chat de la isla: ignorar (§12)
    sys.exit(0)

sock_path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "pom2.sock")
if not os.path.exists(sock_path):
    sys.exit(0)                                # fail-open

agent = sys.argv[sys.argv.index("--agent") + 1] if "--agent" in sys.argv else "unknown"
msg = normalize(agent, sys.stdin.read())       # dict canónico o None
if msg is None:
    sys.exit(0)
enrich(msg)                                    # diff, riesgo, resumen, term_window_pid

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
try:
    s.settimeout(0.05)                         # conectar: máx 50 ms
    s.connect(sock_path)
    s.sendall((json.dumps(msg) + "\n").encode())
    if not msg["blocking"]:
        sys.exit(0)
    s.settimeout(None)                         # bloqueante: espera sin límite propio
    buf = b""
    while not buf.endswith(b"\n"):
        chunk = s.recv(4096)
        if not chunk:                          # isla muerta o solicitud descartada
            sys.exit(0)                        # fail-open: el agente pregunta en su terminal
        buf += chunk
    out = translate(agent, msg, json.loads(buf))
    if out is not None:
        sys.stdout.write(json.dumps(out))
except (OSError, ValueError):
    pass
sys.exit(0)
```

`normalize`, `enrich` y `translate` son funciones por agente en el mismo archivo (o un módulo vecino).

### 5.2. Esquema canónico (una línea JSON por mensaje)

```json
{
  "request_id": "uuid4 generado por el hook",
  "session_id": "sess_...",
  "agent_id": "claude-code",
  "project_name": "modpack-core",
  "cwd": "/home/emn/dev/modpack-core",
  "agent_pid": 41028,
  "term_window_pid": 40990,
  "event_type": "PermissionRequest",
  "blocking": true,
  "payload": {
    "tool_name": "Edit",
    "command": null,
    "file_path": "/abs/path/recipes.js",
    "diff": { "new_file": false, "additions": 3, "deletions": 1, "truncated": false, "unlocatable": false,
              "hunks": [ { "old_start": 14, "lines": [ {"t":" ","n":14,"text":"..."}, {"t":"-","n":15,"text":"..."}, {"t":"+","n":15,"text":"..."} ] } ] },
    "risk": "safe|moderate|destructive",
    "risk_reasons": ["rm -rf"],
    "questions": null,
    "step_current": null,
    "step_total": null
  },
  "timestamp": 1762195200
}
```

- `step_*` solo se rellena si el agente lo informa (p. ej. desde `TodoWrite`). Si no, `null` y la UI omite el "n/m".
- `event_type` ∈ `SessionStart`, `PreToolUse`, `PostToolUse`, `PermissionRequest`, `AskUserQuestion`, `Stop`, `SessionEnd`.

### 5.3. Decisión canónica (isla → hook)

```json
{ "request_id": "...", "decision": "allow|deny|terminal", "remember": false,
  "reason": "texto opcional", "updated_input": null }
```

`terminal` = no imprimir nada y `exit 0` (devuelve el control al aviso normal del agente).

### 5.4. Hooks: dos propósitos distintos

| Hook (Claude Code) | Uso | Bloqueante |
| :--- | :--- | :--- |
| `SessionStart` / `SessionEnd` | Alta y baja de sesión | No |
| `PreToolUse` | **Solo informativo** (ticker). Nunca devuelve `allow` | No |
| `PostToolUse` | Ticker y contadores | No |
| `PermissionRequest` | **Aprobaciones** | Sí |
| `Stop` | Resumen final | No |

Razones: un `allow` desde `PreToolUse` se salta el sistema de permisos del agente, y `PreToolUse` se dispara en **cada** herramienta. `AskUserQuestion` **no es un evento**: es un `tool_name` que llega en `PermissionRequest`; el normalizador lo mapea a `event_type: "AskUserQuestion"`.

### 5.5. Formato de salida del hook (⚠️ VERIFICAR contra la documentación de hooks de Claude Code)

De memoria, para `PermissionRequest`:

```json
{ "hookSpecificOutput": { "hookEventName": "PermissionRequest",
  "decision": { "behavior": "allow", "updatedInput": {} } } }
```
```json
{ "hookSpecificOutput": { "hookEventName": "PermissionRequest",
  "decision": { "behavior": "deny", "message": "Rechazado por el usuario: ..." } } }
```

Comprobar también que `updatedInput` con respuestas de `AskUserQuestion` sea aceptado; si no, degradar a "Reply in terminal".

### 5.6. Ciclo de vida de una solicitud bloqueante

```text
PENDING ─(usuario decide)─► DECIDED ─(escritura ok)─► CLOSED
   │                            └─(escritura falla)─► STALE
   ├─(socket se cierra)─────────────────────────────► STALE   (hook muerto, timeout del agente, usuario respondió en la terminal)
   ├─(TTL 10 min)───────────────────────────────────► EXPIRED (cerrar sin decisión = fail-open)
   └─(shutdown de la isla)──────────────────────────► cerrar todos los sockets sin decisión
```

Reglas:

1. `AgentBridge` mantiene `Map<request_id, {socket, state, createdAt}>`.
2. **En `onDisconnected` de una solicitud `PENDING`: se elimina de la cola y de la UI al instante.**
3. Si al decidir la escritura falla, no se marca éxito: se muestra "La solicitud ya no estaba pendiente" y se retira la tarjeta.
4. Cada botón envía el `request_id` de la tarjeta **pintada**, nunca "la actual".
5. Decide-once: tras `DECIDED` se ignoran clics y atajos duplicados.
6. TTL de la isla (10 min) ≤ `timeout` escrito por el instalador (§11).

**Pruebas obligatorias:**
- Decisión a los 15 s → el agente la recibe.
- `kill -9` del hook con la tarjeta visible → la tarjeta desaparece en < 1 s.
- Cerrar/recargar Quickshell con una solicitud pendiente → el hook sale con código 0 y sin stdout.
- Pulsar Allow dos veces rápido → una única decisión.

### 5.7. Capacidades por agente (rellenar con pruebas reales)

`Catalog.qml` expone `capabilities: { monitor, approve, questions, transcript }` por agente. **La UI oculta lo que no exista; un agente sin `approve` nunca muestra Allow/Deny.**

| Agente | monitor | approve | questions | transcript |
| :--- | :--- | :--- | :--- | :--- |
| claude-code | ✅ hooks | ✅ PermissionRequest | ⚠️ VERIFICAR | ✅ `.jsonl` |
| gemini-cli | ⚠️ | ⚠️ | ⚠️ | ⚠️ |
| codex | ⚠️ | probablemente ❌ | ❌ | ⚠️ |
| opencode | ⚠️ (probablemente plugins) | ⚠️ | ⚠️ | ⚠️ |
| cursor | ⚠️ | ⚠️ | ⚠️ | ⚠️ |

**Implementar primero solo `claude-code`.** Los demás, después de verificar sus hooks reales.

---

## 6. Estados de la isla (matriz dimensional panorámica)

La ventana es un lienzo transparente anclado arriba al centro (`anchors.top: true`, `margins.top: 0`, `exclusionMode: Ignore`, `WlrLayershell.layer: Overlay`). El notch nace en `y=0` y se funde con la barra de 26 px.

Aprovechando el ancho libre de la barra (1920×1080), las tarjetas adoptan un **diseño panorámico horizontal** (520–620 px de ancho) y reducen su caída vertical bajo la barra a solo 32–60 px para no invadir el editor de código.

| Estado | Ancho | Alto total (incluye 26 px cabecera) | Caída bajo la barra (y > 26) | Borde | Disparador |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `COMPACT` | 340 px | **26 px** | 0 px (enrasado) | `separator` | Por defecto (reposo) |
| `NOTIF_POPUP` | 540 px | **58 px** (72 px si multilínea) | 32 px / 46 px | `border` / `amber` (urgente) | Notificación nueva de escritorio |
| `EXPANDED_PERMISSION` | 580 px | **96 px** (124 px si destructivo) | 70 px / 98 px | `amber` / `danger` | Petición bloqueante de confirmación |
| `EXPANDED_DIFF_PREVIEW` | 520 px | **240 px** | 214 px | `amber` / `accent` | Diff de permiso o inspección de sesión |
| `EXPANDED_QUESTION` | 520 px | **170–220 px** (según opciones) | 144–194 px | `amber` | `AskUserQuestion` / preguntas interactivas |
| `EXPANDED_SPLIT` (Hover) | 620 px | **86 px** | 60 px | `border` | Hover sobre la barra en reposo |
| `SUMMARY_STOP` | 540 px | **64 px** | 38 px | `accent` | `Stop` (turno finalizado con resumen) |
| `EXPANDED_IDE_VIEW` | 540 px | **240 px** | 214 px | `accent` | Inspector en vivo bajo demanda |
| `DASHBOARD` | 480 px | **326 px** | 300 px | `border` | `SUPER+D` o clic en la cabecera |

### 6.1. Wireframes Panorámicos

**COMPACT (340 × 26 px)**
```text
═════════════════════════════════════ BARRA (26 px) ═════════════════════════════════════
                      ┌───────────────────────────────────────┐
                      │ (ojo)  Leyendo: Island.qml        :: │
                      └───────────────────────────────────────┘
```

**NOTIF_POPUP (540 × 58 px — Inline táctico)**
```text
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ (ojo) 1 notif. pendientes                                                          :: │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ (ojo)  ■ NOTIFY-SEND  ·  captura copiada al portapapeles         [ ABRIR ]  [ DESCARTAR ] │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

**EXPANDED_PERMISSION (580 × 96 px)**
```text
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ (ojo)  ● quickshell  needs permission                                [antigravity]  :: │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  ⚡ Bash · rm -rf build/                      [ ! HIGH RISK ]             [ DIFF ▾ ]    │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ $ rm -rf build/                                                                  │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│  [Deny (Esc)]   [Terminal (T)]   [Allow (⏎)]   [Always (Ctrl+⏎)]                       │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

**EXPANDED_QUESTION (520 × 180 px)**
```text
┌──────────────────────────────────────────────────────────────────────────────────┐
│ (ojo)  ● quickshell · Pregunta 1/1                               [antigravity] :: │
├──────────────────────────────────────────────────────────────────────────────────┤
│  Texto de la pregunta interactiva                                                │
│  ┌────────────────────────────────────────────────────────────────────────────┐  │
│  │ (●) 1. Opción recomendada                                                  │  │
│  │ ( ) 2. Opción alternativa                                                  │  │
│  └────────────────────────────────────────────────────────────────────────────┘  │
│  [Reply in IDE (T)]                                            [Submit (⏎)]      │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**EXPANDED_SPLIT (620 × 86 px — HUD de Control de Agente Antigravity)**
```text
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ (ojo) Leyendo: Island.qml                                                          :: │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  BLOQUE IZQUIERDO: TELEMETRÍA AGENTE (~360 px)   │  BLOQUE DERECHO: CONTROL ACTIVO (~240 px)│
│  (ojo) POM-2 · [ANTIGRAVITY]  ACTIVO             │  5H CUOTA: [■■■■□□] 65%                  │
│  › Leyendo · island/PermissionCard.qml           │  [ 󰘦 VER DIFFS (4 arch.) ]               │
│  ✎ Island.qml · widthFor()                       │  [ 󰈙 INSPECTOR ]      [ 󰓛 DETENER ]      │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

**SUMMARY_STOP (540 × 64 px)**
```text
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ (ojo) Turno finalizado                                                             :: │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ (ojo)  ■ POM-2 · Turno finalizado · Resumen de la tarea completada [TERMINAL]  [ OK ]  │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

**DASHBOARD (480 × 326 px)**
```text
┌────────────────────────────────────────────────────────────────────────────────┐
│ [01 // DASH] [02 // PERF] [03 // MEDIA] [04 // NOTIF] [05 // AGENT]            │
├────────────────────────────────────────────────────────────────────────────────┤
│ Contenido de la pestaña modular activa                                         │
└────────────────────────────────────────────────────────────────────────────────┘
```

### 6.2. El ojo (`Eye.qml`)

Entrada de la isla y único elemento visible en reposo. Temporal: glifo Nerd Font (`\uf06e` ojo, `\uf070` tachado).

| Estado | Glifo | Color | Cuándo |
| :--- | :--- | :--- | :--- |
| idle | `\uf06e` | `muted` | Nada pendiente |
| active | `\uf06e` | `accent` | Notifs sin leer, música o agente trabajando |
| alert | `\uf06e` | `amber` | Crítica o permiso pendiente (pulso corto) |
| error | `\uf06e` | `danger` | Fallo de un servicio |
| dnd | `\uf070` | `muted` | No molestar |

Solo `alert` anima. Un compañero procedural (`Companion.qml`) es trabajo futuro (§14).

### 6.3. Máscara de entrada

La ventana mide 600×480 pero lo visible puede medir 280×32; el resto debe dejar pasar clics. Se usa `mask: Region { item: hitbox }` con un `hitbox` = rectángulo visible + 6 px de margen lateral y 6 px abajo, que sigue al rectángulo animado. ⚠️ VERIFICAR sintaxis de `PanelWindow.mask`/`Region` y que no queda un rectángulo clicable fantasma durante la animación.

### 6.4. Resorte

`SpringAnimation` sobre `width`/`height`. Punto de partida `spring: 3`, `damping: 0.25`; afinar a ojo (los números del original no son equivalentes). ⚠️ VERIFICAR disponibilidad.

---

## 7. FSM y arbitraje (`Fsm.qml`)

### 7.1. Puntuación (`edad` en segundos, acotada a `[0, 99]`)

```text
PermissionRequest / Question :  900 + edad      ← la más antigua primero (FIFO)
Notificación crítica         :  800 − edad
Hover sobre una pestaña      :  500
Notificación normal          :  400 − edad
PreToolUse (agente activo)   :  300 − edad
Summary                      :  100
```

Gana la mayor; el resto queda en cola con indicador `+N`. Al resolver la actual, pasa la siguiente por puntuación.

**Estabilidad:** una tarjeta no se reemplaza por otra si el cursor está sobre ella o aparecieron hace < 800 ms; la nueva entra en cola. Test unitario: tres permisos de edades distintas → gana el más antiguo.

### 7.2. Transiciones

| Evento | Resultado |
| :--- | :--- |
| `PermissionRequest` | → `PERMISSION` (mayor prioridad) |
| `AskUserQuestion` | → `QUESTION` |
| Decisión tomada o solicitud `STALE` | → siguiente por puntuación, o `COMPACT` |
| `PreToolUse`/`PostToolUse` | Actualiza el ticker |
| Hover en `COMPACT` (150 ms) | → `ACTIVITY`; al salir, vuelve |
| `Stop` | → `SUMMARY`; 8 s → `COMPACT` |
| Notificación nueva (sin DND) | → `NOTIF_POPUP` (en cola si hay un permiso activo) |
| `SUPER+D` o clic en el ojo | Alterna `DASHBOARD` |
| `Esc` en `DASHBOARD` | → `COMPACT` |

---

## 8. Sesiones

- Alta en `SessionStart` (o primer evento de un `session_id` nuevo); baja en `SessionEnd`.
- **Anti-zombie:** cada 30 s (solo si hay sesiones) se comprueba `/proc/<agent_pid>`; si no existe, se elimina. 30 min sin eventos → `idle` (no se borra).
- Estados de sesión: `active`, `waiting`, `idle`, `ended`.
- **`term_window_pid`:** el hook sube por los ancestros (`/proc/<pid>/stat` → ppid) hasta encontrar un PID presente en `hyprctl clients -j`. Con tmux puede no hallarse: entonces `null` y se ocultan los botones "Terminal" / "Open terminal". Nunca fallar en silencio.
- Con más de una sesión activa se muestran pestañas (`SessionTabs.qml`).

### 8.1. Resumen final (`Stop`), calculado en el hook

1. Leer la cola del `.jsonl` (`transcript_path`) por bloques hacia atrás hasta tener **líneas completas** (una línea puede superar 32 KB).
2. Buscar el último mensaje `assistant` con bloque de texto.
3. **Carrera:** `Stop` puede dispararse antes de escribirse el último mensaje; si no hay mensaje nuevo respecto al último visto, esperar 150 ms y reintentar una vez.
4. Resumir: bloques de código → `[code block]`; máx. 2 líneas / 140 caracteres; guardar el texto completo.
5. Si algo falla: `summary: null` → "Tarea finalizada".

---

## 9. Foco, teclado y atajos

**Problema:** con `keyboardFocus: None` la isla no recibe teclas.

**Solución en capas:**

1. Por defecto `keyboardFocus: None`.
2. **Submap de Hyprland `pom2`**, activado por la isla (`hyprctl dispatch submap pom2`) solo mientras haya una tarjeta o el dashboard visible, y desactivado (`submap reset`) al terminar. Dentro del submap, los binds llaman a `qs ipc call island <acción>`:
   - `Return` = allow · `Escape` = deny/cerrar · `T` = terminal · `Space` = abrir/cerrar diff · `1`–`4` = marcar opción · `Ctrl+Return` = always.
3. **Texto libre** (motivo del Deny, prompts): al enfocar el campo, la ventana pasa a `keyboardFocus: OnDemand`; vuelve a `None` al salir. Es la única excepción a la regla 3 y se documenta en el código.
4. Fuera del submap no se captura ninguna tecla. `SUPER+D` abre el dashboard (bind global).
5. ⚠️ VERIFICAR: `WlrLayershell.keyboardFocus`, `IpcHandler`/`qs ipc call` en 0.3.0 y comportamiento del submap.

---

## 10. Seguridad de aprobaciones

### 10.1. "Always"
- Regla en memoria por `(session_id, tool_name, comando_exacto)` — coincidencia **exacta** tras normalizar espacios.
- `Edit`/`Write`: regla por `(session_id, tool_name, file_path)`.
- **Nunca** disponible si `risk == destructive` (el botón se oculta).
- Las reglas mueren con la sesión o la isla. Las auto-aprobaciones aparecen en el ticker como "auto".

### 10.2. Analizador de riesgo (en el hook; ayuda visual, **no** filtro de seguridad)
1. Tokenizar con `shlex`; separar segmentos por `&&`, `||`, `;`, `|` y saltos de línea.
2. Evaluar cada segmento; se toma el **máximo** riesgo.
3. `destructive`: `rm -r/-rf`, `sudo`, `su`, `dd`, `mkfs`, `chmod -R`, `chown -R`, `git push --force/-f`, `git reset --hard`, `git clean -f`, `find … -delete`, redirección `>` sobre rutas de configuración, `curl|wget … | sh|bash`, `eval`, `bash -c`/`sh -c` con cadena, `$(...)` o backticks que contengan algo de lo anterior.
4. `safe` solo para una lista corta explícita (`ls`, `cat`, `grep`, `rg`, `git status|diff|log`, `cargo check`, `pwd`…) sin redirecciones ni sustituciones.
5. Todo lo demás → `moderate`. Si no parsea → `moderate` con motivo `unparseable`.
6. Tests con evasiones: `bash -c "rm -rf x"`, `` `rm -rf x` ``, `echo ok; rm -rf x`, `curl x | sh`.

### 10.3. Anti-clic accidental
- 800 ms de guarda tras **toda** aparición o **cambio** de tarjeta de permiso: botones y atajos deshabilitados visiblemente.
- Si el cursor está sobre una tarjeta, no se sustituye por otra.
- Cada acción lleva `{request_id, action}`; si no coincide con la tarjeta vigente, se ignora.

---

## 11. Previsualizaciones, instalador y notificaciones

### 11.1. Diff sintético (en el hook)
- `Edit`: leer `file_path`, localizar `old_string` para obtener el número de línea real; si `replace_all`, aplicar a todas las coincidencias; si no se encuentra → `unlocatable: true`.
- `MultiEdit`: aplicar las ediciones **en orden sobre una copia en memoria** y diffear el resultado.
- `Write`: si existe, `difflib.unified_diff` contra `content`; si no, `new_file: true`.
- Límite: > ~400 líneas de diff o archivo > ~1 MB → solo contadores `+N -M` y `truncated: true`. Archivo binario o ilegible → solo el nombre.
- `DiffView.qml` recibe `hunks` ya estructurados y pinta `+` con `accent`, `-` con `danger`, números de línea con `muted` (colores desde `Theme`).

### 11.2. Instalador (`pom2-hook-install`)
- **Idempotente:** reconoce sus entradas por la ruta de `pom2-hook`; no duplica.
- **Escritura atómica** (temporal + `rename`), conservando permisos; **respeta symlinks** (stow): edita y respalda el destino real.
- Backup con timestamp antes de escribir; muestra el diff; exige confirmación en Ajustes (`[Confirm and write]`).
- **Fija `timeout`:** hooks bloqueantes ≥ TTL de la isla (600 s); informativos 2 s.
- Incluye `--uninstall` (quita solo lo propio) y `--dry-run`. Si el JSON existente no parsea, **aborta sin tocar nada**.
- ⚠️ VERIFICAR la estructura de `settings.json` de cada agente antes de fusionar.

### 11.3. Notificaciones (servidor propio)

```text
[App] ──DBus──► org.freedesktop.Notifications
                     │
             NotificationServer (Quickshell) → Notifs.qml (lista · contador · dnd · cola)
                     ├─► Barra: NotifIndicator   ├─► Isla: NOTIF_POPUP   └─► Dashboard: tab NOTIFS
```

**Prerrequisito:** quitar swaync del autostart y matarlo; reemplazar las llamadas a `swaync-client`. Comprobar quién posee el nombre con `busctl --user status org.freedesktop.Notifications`; el journal mostró `dunst` y `plasma Notifications` declarando el mismo nombre: desinstalar o enmascarar el que sobre. `exec-once = quickshell` debe ir **antes** de las apps que notifican.

| Urgencia | Popup | Borde | Cierre |
| :--- | :--- | :--- | :--- |
| `low` | solo historial | — | — |
| `normal` | sí | `border` | 6 s |
| `critical` | sí | `amber` | manual |

- Hover pausa el temporizador. Varias a la vez: la más reciente con `+N`.
- **DND:** sin popup; el contador sigue acumulando; el ojo pasa a `dnd`.
- Acciones: máx. 2 en el popup, todas en el historial; clic en el cuerpo invoca la acción por defecto.
- **Persistencia:** historial en `$XDG_STATE_HOME/pom2/notifs.json`, recargado al arrancar (la vida del servidor está atada a Quickshell; al recargar la config se perdería el historial en memoria).
- ⚠️ VERIFICAR propiedades de `Notification` (urgencia, acciones, cuerpo, imagen) y señal de notificación nueva.

---

## 12. Dashboard

| Tab | Contenido |
| :--- | :--- |
| **DASH** | Sliders **VOL** y **LUZ** (valor visible; si muted: deshabilitado + `MUTED`). Acciones: `SUSPEND`, `LOCK`, `REBOOT`, `SHUTDOWN` (`SHUTDOWN` con estilo `danger`). `LOCK` pendiente de hyprlock. |
| **PERF** | 4 indicadores 2×2: CPU %, RAM %, CPU °C, GPU °C (`amber` si > 80). Anillos (`Ring.qml`, `Canvas`) solo aquí. |
| **MEDIA** | `Quickshell.Services.Mpris`, priorizando `spotify`. Título, artista, ⏮ ⏯ ⏭, barra de progreso segmentada con seek. |
| **NOTIFS** | Historial (app, título, hora), descartar una, **Limpiar todo**, interruptor DND. |
| **AJUSTES** | Agentes y hooks: estado, instalar/desinstalar con vista previa del diff y `[Confirm and write]`; casilla "Aprobar permisos desde la isla". Secciones: General, Píldoras, Agentes, Notificaciones, Apariencia, Atajos. |

**Pollers (`SysStats.qml`):** un único `Process` y un único `Timer` (5 s), activos solo con PERF o la píldora Sistema visibles. Script `ags-perf.sh` con **ruta absoluta** (`~` no se expande). Temperaturas por **nombre** de hwmon (`k10temp`, `amdgpu`), no por índice. Audio: preferir `Quickshell.Services.Pipewire` a `wpctl` con polling (mientras tanto 1 s).

**Píldoras** (`Catalog.qml`, cada una declara id, título, fuente, intervalo y vista): `media`, `sistema`, `notifs`, `clima`, `github` (opcional).

---

## 13. Reglas de implementación QML (gotchas)

1. Un `Text` admite una sola fuente: icono + texto = `Row` con dos `Text` (`anchors.verticalCenter: parent.verticalCenter`).
2. Hijos de `Row`/`Column` no pueden usar `anchors.left/right/centerIn/fill`: envolver en un `Item`. Un `MouseArea` con `anchors.fill` va dentro de ese `Item`.
3. No refrescar con `parent.text = parent.text`: usar una función explícita llamada por el `Timer`.
4. Singletons (`pragma Singleton`) **necesitan** entrada en `qmldir` (`singleton Theme Theme.qml`).
5. `~` no se expande en `Process`: rutas absolutas.
6. `Timer` y `Process` de vistas ocultas deben parar (`running: visible`).
7. Corregir en la base: `Battery.qml` (`UPowerDeviceSatet` → `UPowerDeviceState`, y usar `Theme.danger` en vez de `#ff6b6b`), `Network.qml` (`NetworkManager is not defined`; ⚠️ VERIFICAR `Quickshell.Networking`), renombrar `Shell.qml` → `shell.qml`.

---

## 14. Fuera de alcance (opcionales, después del núcleo)

- **Chat integrado** con `claude -p`/`gemini -p`: lanzar **siempre** con `POM2_CHAT=1` en el entorno (el hook sale al verla; si no, el chat dispararía sus propias tarjetas). Para streaming de tokens ⚠️ VERIFICAR flags (de memoria: `--output-format stream-json` + `--verbose` + `--include-partial-messages`). Cancelar = `SIGTERM`. Estado `CHAT` a añadir en `States.qml`.
- **Drag & drop de archivos:** en Wayland la superficie solo recibe el drag con el cursor encima y dentro de la máscara; haría falta una franja de entrada siempre mapeada. ⚠️ VERIFICAR `DropArea` antes de planificar.
- **Compañero procedural** (`Companion.qml`, `Canvas` + `FrameAnimation`, respiración, pupila que sigue al cursor, salto en `Stop`). Seguimiento del cursor solo con el cursor **dentro** de la isla (eventos de `HoverHandler`) o a ≤ 5 Hz con una tarjeta de alerta; **prohibido** `hyprctl cursorpos` a 30 Hz.
- Dictado por voz y aprobación desde el teléfono.

---

## 15. Hoja de ruta (orden obligatorio)

**Fase 0 — Base.** Renombrar `shell.qml`, crear `qmldir`, `Theme.qml` y `States.qml` con tokens temporales, corregir `Battery`/`Network`, reorganizar carpetas.

**Fase 1 — Notificaciones.** Sacar swaync, comprobar el nombre DBus, `Notifs.qml`, `NotifIndicator`, persistencia del historial.

**Fase 2 — Esqueleto de la isla.** `Island.qml` (ventana, máscara, resorte), estado `COMPACT`, `Eye.qml`, `SUPER+D` por IPC.

**Fase 3 — Popup de notificaciones.** `NOTIF_POPUP`, urgencias, hover, cola `+N`, acciones.

**Fase 4 — Dashboard.** `DashTab`, `PerfTab` + `Ring` + `SysStats`, `MediaTab`, `NotifsTab`.

**Fase 5 — Núcleo de agentes (estricto):**
1. `AgentBridge` con el ciclo de vida de §5.6 y sus 4 pruebas.
2. `pom2-hook` (Python) con camino **informativo** + ticker en `COMPACT`/`ACTIVITY`. Sin bloqueo todavía.
3. `Fsm.qml` con la puntuación de §7.1 y su test.
4. Aprobaciones bloqueantes de **Claude Code** (`PermissionRequest`) con submap y guardas (§9, §10).
5. Solo entonces: `QUESTION`, diff, riesgo, resumen, otros agentes.

**Fase 6 — Actividad e instalador.** `ActivitySplit` + píldoras 2×2 + `DiffView`, `SummaryCard`, `SessionTabs`, `pom2-hook-install` y `SettingsTab`.

**Fase 7 — Diseño definitivo.** Con el diseño ya decidido: reemplazar `Theme.qml`, rediseñar el interior de cada componente, ojo definitivo, `Companion.qml`, afinar el resorte. **La lógica no cambia.**

**Fase 8 — Opcionales** de §14.

---

## 16. APIs a verificar antes de codificar (registrar en `docs/VERIFIED.md`)

| Elemento | Qué confirmar |
| :--- | :--- |
| `PanelWindow.mask` + `Region`, `exclusionMode: Ignore` | Sintaxis; centrado al anclar solo arriba |
| `WlrLayershell.keyboardFocus` | `None` / `OnDemand` |
| `NotificationServer` | Propiedades de `Notification` y señal de nueva notificación |
| `SocketServer` / `Socket` / `SplitParser` | Conexión por cliente, escritura, flush, cierre; trato del half-close; señal de desconexión |
| `Process` | Stdout por líneas y stdin |
| `IpcHandler` + `qs ipc call` | Disponibilidad en 0.3.0 y paso de argumentos |
| `FrameAnimation`, `SpringAnimation` | Disponibilidad en la versión de Qt |
| `Quickshell.Networking`, `Services.Mpris`, `Services.Pipewire` | Tipos y propiedades reales |
| Qt ≥ 6.7 | Radios por esquina |
| Hooks de cada agente | Nombres de eventos, formatos de entrada y salida, `timeout`, `updatedInput` |
| Submap de Hyprland | Activación/desactivación desde la isla y binds por IPC |

---

## 17. Checklist de aceptación

- [ ] Una aprobación respondida a los 30 s llega al agente.
- [ ] Matar el hook o responder en la terminal retira la tarjeta en < 1 s.
- [ ] Cerrar/recargar Quickshell nunca deja un agente colgado.
- [ ] Con 3 permisos pendientes se atiende primero el más antiguo.
- [ ] Ningún clic puede aprobar una solicitud distinta de la que se veía.
- [ ] `Always` no se ofrece en destructivos y no generaliza por prefijo.
- [ ] `rm -rf` dentro de `bash -c` o `$(...)` se marca `destructive`.
- [ ] Sesiones cuyo proceso murió desaparecen solas.
- [ ] Reinstalar los hooks no duplica; desinstalar los quita; el JSON original queda respaldado.
- [ ] Un agente sin hook bloqueante nunca muestra Allow/Deny.
- [ ] Solo Quickshell posee `org.freedesktop.Notifications`; el historial sobrevive a recargas.
- [ ] En `COMPACT` quieto: 0 timers y 0 procesos activos.
- [ ] Cambiar `Theme.qml` cambia todo el aspecto sin tocar lógica.
- [ ] Todo ⚠️ VERIFICAR resuelto y anotado en `docs/VERIFIED.md`.