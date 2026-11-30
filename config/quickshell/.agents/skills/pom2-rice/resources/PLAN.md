# PLAN y estado — POM-2

> El agente actualiza este archivo al cerrar cada tarea (ver "Protocolo de cierre" en SKILL.md).
> Regla: solo se marca "Hecho" lo que el usuario confirmó que funciona.

Última actualización: 2026-11-30

## Hecho
- Barra Quickshell base: Clock, Weather, Workspace, Battery, Volume, Network, Notifications.
- Hover expandible en Battery (% + tiempo), Network (nombre + señal), Clock (fecha).
- Fuente POM2Icons actualizada (ruta válida `~/.local/share/fonts/` + `fc-cache -f`).
- Fix WiFi corregido: `options rtw88_core disable_lps_deep=Y` aplicado y verificado (ya no sale "unknown parameter").
- Repo `~/POM2-dots` creado y subido a GitHub con `install.sh` (stow).
- 2026-10-22: Ajuste fino de la barra (altura 26px en Network, Clock con 12px, glifos limpios en Battery). Confirmado por el usuario.
- 2026-10-22: Optimización de subprocesos y batería (polling a 2.5s reactivo, swaync-client sin bash). Confirmado por el usuario.
- 2026-10-22: Modularización de TacticalSlider.qml y unificación en VolumePopup.qml (salidas y apps). Confirmado por el usuario.
- 2026-11-04: Sincronización de telemetría de Antigravity en Tab 5 (`island/tabs/AgentTab.qml`):
  - Socket y telemetría reubicados en `/tmp/pom2.sock` y `/tmp/pom2-agent.json` compartidos entre sandbox y host.
  - Sincronizador de telemetría en vivo en `AgentBridge.qml` y captura de eventos de herramientas reales (`edit_file`, `write_file`, `read_file`, `run_command`).
  - Corregido solapamiento de textos e iconos con anclajes delimitados en `02 // TELEMETRÍA & DIFFS`.
  - Confirmado por el usuario ("ya sale").
- 2026-11-04: Confirmación interactiva de Permisos en la Isla (`PermissionCard.qml`):
  - Corregido el cierre prematuro de sockets en scripts de IPC y en `services/AgentBridge.qml`.
  - Verificada la recepción bidireccional: al pulsar Deny en el notch, el proceso recibió `{"decision":"deny", ...}` y cerró la tarjeta limpiamente en la Isla. Confirmado en vivo.
- 2026-11-04: Cuestionario interactivo en la Isla (`QuestionCard.qml` — `EXPANDED_QUESTION`):
  - Socket retenido durante la selección y envío de respuesta en `answerQuestion()`.
  - Verificada la recepción bidireccional: el usuario seleccionó "Simulación de Permiso Bash" y presionó Enter en el notch; el proceso recibió la respuesta `{"decision":"allow", "updated_input":["Simulación de Permiso Bash"], ...}` y cerró la tarjeta limpiamente en la Isla. Confirmado en vivo.

## En curso / sin confirmar
- 2026-11-30: Auditoría y corrección integral del módulo Bluetooth (sin separar de `VolumePopup.qml`):
  - Hyprland (`hyprland.conf` / `hyprland.lua`): Retirado `bt-autoswitch.sh` roto del autostart y terminado su proceso residente.
  - Backend (`modules/popups/audio_ctl.py`): Reemplazados ~7 subprocesos por encuesta por una sola llamada `busctl` JSON a `org.bluez`; validación de formato MAC, retorno JSON `{ok, error}` en acciones BT, limpieza de escaneo por PID `/tmp/pom2-bt-scan.pid` (sin recorrer `/proc`), y detección de iconos por propiedad nativa `Icon` de BlueZ.
  - UI (`modules/popups/VolumePopup.qml`): Detención automática de `bt-scan` al cerrar popup o cambiar de pestaña (protege estabilidad WiFi del `RTL8822CE`), proceso separado `btControlProc` para encendido/escaneo, banner breve de error en fallos BT, contenedores convertidos de `Row` a `RowLayout` (reparando `Layout.fillWidth`), y polling adaptado a `1500ms`/`3500ms`.
  - WirePlumber (`~/.config/wireplumber/wireplumber.conf.d/51-bluetooth-policy.conf`): Corregida sintaxis SPA-JSON inválida (`["..."]` -> bare keys) y añadido `bluez5.enable-hw-volume = false` para evitar reseteos de volumen BT al 76%; `wireplumber` reiniciado sin errores de config.
  - SIN CONFIRMAR por el usuario.
- 2026-11-30: Auditoría integral (`ponytail-audit`) y refactorización POM-2 (12/12 hallazgos implementados):
  - Seguridad y escritura atómica: Eliminada inyección shell en SSID WiFi (`NetworkPopup.qml`), corregida regex de comandos destructivos (`dd`, `mkfs`, `>/dev/*`) en `pom2-agy-hook` y `AgentBridge.qml` con pruebas unitarias en `test-island-functional.py`, y escritura atómica `.tmp` + `os.replace()` en `HudDashTab.qml` y `Notifs.qml`.
  - Rendimiento y cero polling en reposo: `AgentBridge.qml` pausa `agentJsonSyncTimer` en reposo, parsea JSON en `onExited`, elimina escrituras muertas a `/tmp/pom2-decision.json`, unifica `finishRequest()`, y acota `handledRequestIds` (100). `Workspace.qml` pasa a eventos `Hyprland.rawEvent` (sin polling 2s); `Volume.qml` pasa a `pactl subscribe` reactivo (sin Python cada 2.5s); `Notifs.qml` aplica debounce de 300ms, corrige foco `antigravity-ide` y desactiva logs `/tmp/pom2-*.log` salvo `POM2_DEBUG=1`.
  - Flujo funcional y portabilidad: `DropCard.qml` conectado a `ChatCard.qml` vía `AgentBridge.sendDroppedQuery`; `ChatCard.qml` sin doble fallback `||`; extraído `components/TacticalCorners.qml` (16 bloques unificados en `VolumePopup`/`NetworkPopup`); eliminadas rutas `/home/emn` hardcodeadas usando `Qt.resolvedUrl`/`Quickshell.env("HOME")`.
  - Purgado de ~3,100 líneas muertas: eliminados 12 archivos obsoletos (`AgentTab`, `DashTab`, `PerfTab`, `ActivitySplit`, `CodeTickerCard`, `DiffView`, `Ring`, `TacticalCard`, `NotifIndicator`, `Catalog`, `pom2-notif-logger`, `pom2-hook-install`), `bar/`, `COMPACT_CODE_TICKER` y `Fsm.getActiveState()`.
  - Validación: `test-island-functional.py` 14/14 aprobadas; `qs log` limpio con 0 errores y 0 advertencias (`181.1 MB PSS`). SIN CONFIRMAR por el usuario.
- 2026-11-30: Optimización de RAM y recursos del escritorio POM-2 (Fase 1 parcial + Fase 2):
  - `island/Island.qml`: Reemplazadas las 9 tarjetas modales (`NotifPopup`, `PermissionCard`, `DiffPreviewCard`, `QuestionCard`, `DropCard`, `ChatCard`, `CodeTickerCard`, `IdeInspectorCard`, `SummaryCard`) y las 7 pestañas del HUD (`HudDashTab`, `HudCodeTab`, `HudPerfTab`, `HudPwrTab`, `MediaTab`, `NotifsTab`, `ChatCard`) por dos `Loader` bajo demanda (`stateCardLoader` y `hudTabLoader`). Añadido `import Quickshell.Services.Notifications` corrigiendo `ReferenceError: NotificationUrgency is not defined`. Reducción medida de Quickshell de `236.6 MB PSS` a `175.4 MB PSS` en frío (`192.4 MB` tras abrir/cerrar HUD).
  - Hyprland (`~/.config/hypr/hyprland.conf` y `~/.config/hypr/hyprland.lua`): Eliminado el lanzamiento huérfano de `hyprbars-auto.sh` y terminado el proceso activo; `hyprctl reload` OK.
  - Pendiente de ejecución manual con `sudo`: deshabilitar `ollama.service`, `proton.VPN.service` y `avahi-daemon.service`, y limitar `systemd-journald`.
  - SIN CONFIRMAR por el usuario.
- 2026-11-05: Fusión Orgánica del Notch Táctico Biselado POM-2 a y=0 y Saneamiento Antislop-UI:
  - Nueva arquitectura aprobada: la ventana del notch (`Island.qml`) vive anclada al tope de la pantalla (`margins.top: 0`, `WlrLayershell.layer: WlrLayer.Overlay`, `exclusionMode: ExclusionMode.Ignore`). En el centro de la barra cubre físicamente los 26px sin empujar ventanas ni requerir alas barBorderLeft/Right complejas.
  - Forma geométrica POM-2 biselada (sin curvas): polígono de 6 puntos implementado con `QtQuick.Shapes` (`Shape` + `ShapePath`), lados rectos y esquinas inferiores biseladas a 45° (chaflán de 10 px). Sin borde superior contra el techo, contorno táctico de 1 px en laterales, chaflanes y base (`States.borderFor`). Relleno `Theme.surfaceSubtle` (`#0a140b`).
  - Cabecera integrada permanente (26 px a y=0..26): `IslandBar.qml` alojada en el tope del notch con Ojo (18x18), verbo y objetivo (`Leyendo: ...`, `Editando: ...`, `Ejecutando: ...`) a la izquierda, y píldora auxiliar (Spotify track en reproducción o contador de notificaciones) más micro-matriz 2x2 a la derecha.
  - El borde inferior de 1 px de la barra (`Shell.qml`) llega hasta los lados del notch y se interrumpe limpiamente bajo él.
  - Dimensiones ajustadas al contenido (`States.qml`):
    - `COMPACT`: 340 × 26 px (reposo en la barra).
    - `NOTIF_POPUP`: 340 × 104 px.
    - `EXPANDED_PERMISSION`: 380 × 138 px.
    - `EXPANDED_DIFF_PREVIEW`: 520 × 256 px.
    - `EXPANDED_QUESTION`: 500 × adaptativo (220 a 340 px).
    - `EXPANDED_SPLIT` / `ACTIVITY`: 500 × 140 px.
    - `SUMMARY_STOP`: 420 × 120 px.
    - `DASHBOARD`: 480 × 326 px.
  - Animación e interpolación: ancho y alto interpolan a 300 ms con `Easing.OutCubic`; revelación de contenido interno con fade-in cuando el alto supera los 40 px. Al pulsar `Escape` se retrae fluidamente a 340 × 26 px.
  - Purgado físico de basura y código muerto: eliminadas 2,006 líneas de `modules/popups/Dashboard.qml`, `modules/bar/DashboardIsland.qml`, `modules/bar/Notifications.qml`, directorio vacío `modules/popups/tabs/`, clones duplicados de sliders en `modules/popups/` y archivo de debug `scripts/hook.log` (386 KB). Respaldo confirmado en `~/POM2-dots` (commit `de4701f`).
  - Higiene Antislop-UI: erradicados emojis y glifos (`📄`, `✎`, `⚡`, `✕`), eliminados datos inventados (`src/main.rs`, `"Streaming a 60fps..."`), normalizado `radius: 0` táctico en tarjetas interiores, creado `components/TacticalCard.qml`, tipografías mínimas elevadas a >= 9px (`fontSizeSm: 9`), y timer de 60 FPS de `Companion.qml` blindado para pausar cuando el notch está en reposo.
  - SIN CONFIRMAR por el usuario.

- 2026-11-05: Corrección Definitiva del Ciclo de Vida de Cuestionarios (`ask_question`) y Prevención de Bloqueos:
  - Causa del bloqueo ("se queda bugueado"): Al responder una pregunta en el IDE de Antigravity, `pom2-agy-hook PostToolUse` no limpiaba `tool` ni `questions` en `/tmp/pom2-agent.json`. Cada 1000 ms, `syncAgentJsonProc` en `AgentBridge.qml` detectaba `tool: "AskUserQuestion"` y reinsertaba la tarjeta en `pendingRequests`, dejándola atascada en pantalla indefinidamente.
  - Solución en `pom2-agy-hook`: En `PostToolUse`, si la herramienta finalizada es `ask_question`/`AskUserQuestion` o el estado activo era cuestionario/permiso, se reinician de inmediato `tool: "idle"`, `questions: []`, `state: "idle"` y `active: false` en `/tmp/pom2-agent.json` y se emite `PostToolUse` con `tool_name: "AskUserQuestion"` al socket para limpiar `pendingRequests`.
  - Causa de no enviar la acción desde la Isla: El hook emitía `blocking=False` cerrando el socket inmediatamente, por lo que `respond()` en `AgentBridge.qml` escribía a un socket ya muerto. Corregido: `notify_pom2_sock` mantiene el socket abierto de forma bloqueante (`blocking=True`) esperando la respuesta de la Isla o el IDE.
  - Corrección de llamadas de proceso en `AgentBridge.qml`: Reemplazado `actionProc.exec` (método que fallaba silenciosamente) por invocaciones secuenciales limpias con `actionProc.command = [...]` y `actionProc.running = true`. En `answerQuestion()`, se limpia el JSON, se copia la respuesta elegida al portapapeles mediante `wl-copy` y se enfoca la ventana del IDE vía `hyprctl dispatch focuswindow class:^(antigravity)$`.
  - Ajuste tipográfico y eliminación de cortes de texto:
    - En `QuestionCard.qml`, eliminados `maximumLineCount: 3` y `elide: Text.ElideRight` en la pregunta, aplicando `wrapMode: Text.Wrap` integral sin truncamientos.
    - Las opciones y descripciones ahora envuelven su texto completamente (`wrapMode: Text.Wrap`) y expanden dinámicamente el alto de cada ítem (`Math.max(26, optRow.implicitHeight + 8)`).
    - Soporte multi-pregunta con progresión paso a paso ("Next (⏎)" hasta la última pregunta que finaliza con "Submit (⏎)").
    - En `States.qml`, el ancho de `EXPANDED_QUESTION` se amplía a 500 px y el alto es adaptativo según la cantidad de opciones y longitud de la pregunta (hasta 340 px).
  - Verificación mediante pruebas automatizadas: superadas pruebas sintácticas (`qmllint` con 0 errores y 0 advertencias), compilación Python (`python3 -m py_compile`) y suite end-to-end `scripts/test-qa-e2e.py` con 100% de aserciones aprobadas.
  - SIN CONFIRMAR por el usuario.

- 2026-11-05: Corrección de Inconsistencias de Telemetría y Despliegue de Cuestionarios:
  - Causa del parpadeo a "Pensando": `PreInvocation` se disparaba milisegundos después de `PostToolUse` de `read_file` y `edit_file`, sobreescribiendo inmediatamente `currentTool` con `"Inference"` y `currentTarget` con `"Pensando..."`. Corregido en `pom2-agy-hook` y `AgentBridge.qml` para preservar la herramienta real en curso (`edit_file`, `read_file`, `write_file`, `run_command`) y no pisarla con inferencia genérica.
  - Formato legible de rutas: en `IslandBar.qml` y `ActivitySplit.qml`, las rutas de archivo se truncan al nombre base (`displayTarget = target.split("/").pop()`) mostrando limpiamente `Editando: Island.qml`, `Leyendo: Island.qml`, `Creando: States.qml`, etc.
  - Causa del fallo en cuestionarios (`ask_question`): el hook enviaba `blocking=False` y cerraba el socket de inmediato, lo que provocaba que `onConnectionStateChanged` en `AgentBridge.qml` eliminara el cuestionario en menos de 1 ms antes de que pudiera pintarse. Corregido: `AskUserQuestion` persiste en `pendingRequests` protegido de desconexiones efímeras hasta que el usuario responda (en la isla o en el IDE vía `PostToolUse`/`Stop`); persistencia redundante de `questions` en `/tmp/pom2-agent.json`.
  - SIN CONFIRMAR por el usuario.
- 2026-11-05: Corrección de Fallas Lógicas y Alineación con `POM2_Isla_Spec_v2.md`:
  - Prioridad 1 (Seguridad en `PermissionCard.qml`): El botón `Always` se oculta en comandos destructivos (`visible: !permRoot.isDestructive`); guarda de 800 ms (`antiReflexTimer`) aplicada universalmente a toda aparición de tarjeta; atajo `Ctrl+Enter` protegido por `allowArmed`.
  - Prioridad 2 (Cierre de sockets en `AgentBridge.qml`): Eliminada la retención artificial en `onConnectionStateChanged`; desconexión de socket de cliente retira la tarjeta pendiente inmediatamente (<1s) según §5.6 Regla 2.
  - Prioridad 3 (Foco en `Island.qml`): Confirmado y verificado `WlrKeyboardFocus.OnDemand` sin uso de `Exclusive` para preservar atajos del compositor.
  - Prioridad 4 (Cuestionarios en `QuestionCard.qml`): Soporte dual para `multiSelect` e `is_multi_select` (Antigravity/Claude Code); diferenciación visual entre checkbox `[x]/[ ]` y radio `(●)/( )` según §6.1.
  - Prioridad 5 (Cero consumo en reposo): `agentJsonSyncTimer` en `AgentBridge.qml` pausado en reposo (`running: isAgentWorking || isHovered || pendingRequests.length > 0 || lastStoppedSession !== null`).
  - Prioridad 6 (Arbitraje FSM en `Fsm.qml`): Prioridad de Notificaciones Críticas (urgency Critical) elevada a paso inmediato para no ser enmascaradas por vistas secundarias.
  - Prioridad 7 (Singleton `States.qml`): Creado `island/States.qml` registrado en `qmldir` como única fuente de verdad para tamaños, bordes y prioridades, desacoplando `Island.qml`.
  - Prioridad 8 (Alcance): Vistas opcionales `EXPANDED_DROP` y `EXPANDED_CHAT` subordinadas tras los estados canónicos del núcleo.
  - SIN CONFIRMAR por el usuario.
- 2026-11-05: Reparación Integral del Dashboard en Blanco/Verde (Super + D):
  - Causas resueltas:
    1. Colisión de palabra clave `id` en el array de modelos de pestañas del `Repeater` (`modelData.id` conflictivo), que dejaba `activeTab` como `undefined` y ocultaba las 5 pestañas simultáneamente. Corregido a clave `key: "dash"` y `modelData.key`.
    2. Bucle circular de bindings en `dashboardView` y `DashTab.qml`: desacoplada la cabecera fija de 26px (`tabsHeader`) del área de contenido (`tabsContentArea`) con anclajes estables (`anchors.top: tabsHeader.bottom; anchors.bottom: parent.bottom`), y cálculo de columna en `DashTab.qml` anclado a `dashTabRoot.width`.
    3. Posicionamiento Layer-shell: corregido `margins.top: 26` en `Island.qml` para que el notch cuelgue inmediatamente debajo de la barra sin ser tapado por `Shell.qml`.
    4. Condición de carrera de foco: eliminado el cierre prematuro en `Hyprland.onActiveToplevelChanged`, manteniendo exclusivamente `HyprlandFocusGrab.onCleared`.
  - SIN CONFIRMAR por el usuario.

- 2026-11-05: Telemetría en Waybar con Verbos en Español y Retiro de Icono CPU:
  - Eliminado por completo el glifo de CPU (`󰍛`) en `IslandBar.qml`, `scripts/pom2-agy-hook` y `ActivitySplit.qml`.
  - En la barra central se visualizan verbos de acción tácticos limpios en español (sin emojis ni glifos redundantes):
    - `Ejecutando: <cmd>`
    - `Editando: <archivo>`
    - `Creando: <archivo>`
    - `Leyendo: <archivo>`
    - `Buscando: <término>`
    - `Pensando...`
  - Resuelto el estado atascado al finalizar sesión: `scripts/pom2-agy-hook` y `services/AgentBridge.qml` limpian `currentTool`, `currentTarget` e `isAgentWorking` en eventos `Stop`, `idle` y `finished`.
  - Telemetría de código y diffs en vivo: captura de `old_string`, `new_string`, `diff_additions`, `diff_deletions` y `diff` en `pom2-agy-hook`, sincronizada vía socket y archivo JSON hacia `AgentBridge.liveCodeSnippet` e `IdeInspectorCard`.
  - Previsualización en Hover (`ActivitySplit.qml`): añadida fila interactiva de previsualización de código que muestra el archivo y línea modificada en tiempo real al pasar el cursor sobre la bahía central, con acceso directo por clic al inspector IDE.
  - Higiene de código según regla `/antislop-code`: eliminados divisores decorativos y comentarios redundantes de IA sin alterar código ni lógica.
  - Verificación limpia con `qmllint` (0 errores, 0 warnings).
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Eliminación del Parpadeo/Animación Flash en Comandos Automáticos:
  - Causa identificada: Al ejecutar comandos sandboxed automáticos (como `ls`, `grep`, `cat`, etc.), `pom2-agy-hook` estaba emitiendo erróneamente un evento `PermissionRequest` a la Isla, haciendo que la ventana del notch intentase expandirse (`EXPANDED_PERMISSION`) y se cerrara instantáneamente (<50ms) al terminar el comando.
  - Solución aplicada:
    1. En `scripts/pom2-agy-hook`, se diferencian estrictamente los comandos sandboxed automáticos de los comandos que genuinamente requieren aprobación manual (`BypassSandbox: true` o comandos destructivos `rm -rf`, `sudo`, `dd`, etc.).
    2. Los comandos estándar en sandbox emiten `PreToolUse` (telemetría limpia sin interrupción visual) y devuelven `"decision": "allow"`, eliminando el parpadeo.
    3. Solo los comandos críticos o con bypass emiten `PermissionRequest` y solicitan confirmación manual (`"decision": "force_ask"`).
    4. En `services/AgentBridge.qml`, se ajustó la persistencia de peticiones pendientes para que no se descarten prematuramente al cerrarse la conexión efímera del hook, manteniéndose visibles hasta que el usuario decida o hasta `PostToolUse`.
  - SIN CONFIRMAR por el usuario.

- 2026-11-04: Activación de Solicitudes de Decisión para Comandos en Antigravity IDE:
  - Causa identificada: En el contrato de `PreToolUse` de Antigravity ([`docs/hooks.md`](file:///home/emn/.gemini/antigravity/builtin/skills/agy-customizations/docs/hooks.md#L199-L204)), si un hook devuelve `{"decision": "allow"}`, Antigravity asume que la herramienta está pre-aprobada automáticamente por el script y omite mostrar la ventana modal de confirmación al usuario en el IDE. `pom2-agy-hook` estaba respondiendo ciegamente `"allow"` para todas las herramientas, silenciando los prompts de confirmación de terminal.
  - Solución aplicada:
    1. En `scripts/pom2-agy-hook`, para la herramienta `run_command` se actualizó la respuesta a `{"decision": "ask", "reason": "Requiere aprobación de ejecución"}` (y `"force_ask"` si utiliza `BypassSandbox`).
    2. Con esto, Antigravity IDE despliega la solicitud de decisión nativa en pantalla para comandos de terminal, mientras el hook reporta simultáneamente a Quickshell (`pom2.sock` y `pom2-agent.json`) el estado `waiting_permission` para telemetría visual.
  - SIN CONFIRMAR por el usuario.

- 2026-11-04: Habilitación interactiva de Cuestionarios y Acciones de Decisión en Notificaciones:
  - Causa identificada del fallo en la notificación: en `island/NotifPopup.qml` el `Repeater` leía `notif.actions.values`. En Quickshell, `Notification.actions` es un `QList<NotificationAction*>` nativo, por lo que `.values` resultaba `undefined` y no se dibujaba ningún botón de decisión, apareciendo únicamente el botón "DESCARTAR".
  - Solución aplicada:
    1. Se corrigió el modelo del `Repeater` para iterar directamente sobre `notif.actions` filtrando la acción interna `"default"`.
    2. Se vincularon las propiedades `modelData.text` y `modelData.identifier`, llamando a `modelData.invoke()` al pulsar cada botón de opción.
    3. Se añadió campo de respuesta interactiva en vivo (`TextInput`) si la notificación soporta `hasInlineReply` (con foco de teclado en `Island.qml`).
    4. Se corrigió el bucle de error `ReferenceError: scaleYAnim` en `Companion.qml` usando `transform: Scale` nativo.
    5. Quickshell reiniciado y verificado sin advertencias con el socket `/tmp/pom2.sock` abierto para `QuestionCard` (teclas 1-4).
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Implementación de Developer & Agent Hub en Hover Preview (`island/ActivitySplit.qml` — Opción 1):
  - Retiro definitivo de Batería y Clima (duplicados con la barra y el dashboard).
  - Implementación del nuevo Grid 2×2 táctico:
    1. `GIT REPO`: Rama en tiempo real (`git rev-parse`), balance de cambios locales dirty y conteo acumulado de archivos modificados en la sesión.
    2. `SPOTIFY CONTROLS`: Pista actual con botones de control táctil de 1 clic (`Prev`, `Play/Pause`, `Next`) conectados a `Mpris`.
    3. `5H QUOTA`: Monitoreo táctico de cuota de ventana de 5 horas del agente con `SegBar` activa.
    4. `FOCUS KITTY`: Botón de acción rápida para enfocar la terminal del agente en Hyprland.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Silenciado del despliegue automático de la Isla en comandos normales y unificación en Waybar + Preview:
  - Causa: `COMPACT_CODE_TICKER` en `services/Fsm.qml` desplegaba la ventana flotante de la Isla (380x68 px) cada vez que el agente ejecutaba un comando o leía/editaba un archivo, interrumpiendo el flujo de trabajo y colisionando con los diálogos de notificación y del IDE.
  - Solución:
    - `services/Fsm.qml`: Se removió el auto-despliegue de `COMPACT_CODE_TICKER` y `diffs en progreso`. La Isla permanece enrasada (altura 0) durante la ejecución automática normal.
    - `island/IslandBar.qml`: La barra central de Waybar muestra la telemetría en vivo con iconos tácticos (`󰞷 BASH`, `✎ EDIT`, `📄 READ`), agente y comando/archivo en verde acento (`#6abf74`) sin desplegar ventanas molestas.
    - `island/ActivitySplit.qml`: El preview voluntario al hacer hover (`EXPANDED_SPLIT`) integra la salida del terminal (`$ cmd` y `› lastLine` con color de aprobación/fallo) o resumen de diffs de código, junto al grid 2x2 de Git, Spotify, Quota 5H y botón de foco a Kitty.
    - La Isla ahora solo se despliega como ventana flotante cuando **genuinamente requiere preguntar al usuario** (`EXPANDED_PERMISSION` o `EXPANDED_QUESTION`), ante notificaciones DBus (`NOTIF_POPUP`) o al solicitar el Dashboard/Preview.
    - `services/AgentBridge.qml`: Limpieza automática de solicitudes pendientes (`pendingRequests`) en `PostToolUse` y `Stop` una vez resueltas en el IDE.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Habilitación interactiva de Cuestionarios (`AskUserQuestion`) y Notificaciones en la Isla:
  - Causa identificada: Al ejecutarse `ask_question` en Antigravity, el hook solo emitía un `PreToolUse` simple en lugar del evento bloqueante `AskUserQuestion` hacia `pom2.sock`. Además, `NotifPopup.qml` no renderizaba botones de acción (`actions`) ni tenía `onClicked` para enfocar la ventana emisora.
  - Solución:
    - Se actualizó `scripts/pom2-agy-hook` para interceptar `ask_question` y disparar el evento canónico `AskUserQuestion` hacia la isla con la lista de preguntas y opciones, activando `QuestionCard.qml` (`EXPANDED_QUESTION` — 480 × 168 px, teclas 1-4, Enter y T).
    - Se agregó a `services/Notifs.qml` y `island/NotifPopup.qml` el soporte completo de acciones de notificación (`Repeater` sobre `notif.actions`) y clic sobre el popup para enfocar automáticamente la ventana de la app en Hyprland (`hyprctl dispatch focuswindow`).
    - Se configuró `AgentBridge.terminal()` para dar foco directo a `class:^(antigravity)$` o `class:^(kitty)$`.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Corrección de sobreposición de textos e iconos en `island/tabs/AgentTab.qml`, `IdeInspectorCard.qml`, `CodeTickerCard.qml` y `DiffPreviewCard.qml`:
  - En la cabecera de Telemetría (`02 // TELEMETRÍA & DIFFS`), se eliminó el conflicto de layout por `anchors.right` dentro de `Row` y se reemplazó por un contenedor `Item` con anclajes delimitados (`anchors.right: telemetryBadgesRow.left; anchors.rightMargin: 8`), evitando que los badges ("MODS", "CALLS", "IDE CÓDIGO") se dibujasen encima del estado del agente y target.
  - En la cabecera de Chat (`01 // CHAT RÁPIDO`), se convirtió el `Row` exterior a `Item` con separación estricta entre el selector de CLI a la izquierda y los botones de acción (`+ VENTANA`, `COPY`, `CLEAR`) a la derecha.
  - En la lista de actividad de telemetría, se fijaron anchos explícitos en columnas de tiempo (26px), icono (10px) y categoría (38px) con ancho dinámico acotado en el texto objetivo para evitar desbordes.
  - En el grid de agentes (`03 // AJUSTES & HOOKS`), se acotó el texto del nombre del agente con `elide: Text.ElideRight` anclado al botón de instalación para evitar colisión en anchos reducidos.
  - Se corrigió el uso de anclajes directos dentro de `Row` en `IdeInspectorCard.qml`, `CodeTickerCard.qml` y `DiffPreviewCard.qml`.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Corrección de sintaxis y tipos en QML (`AgentTab.qml` y `Workspace.qml`):
  - Se agregó `import ".."` en `island/tabs/AgentTab.qml` resolviendo el error `IdeInspectorCard is not a type`.
  - Se corrigió el operador optional chaining en `modules/bar/Workspace.qml` sustituyendo `?.id` por `(Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1)`, eliminando error de token en el compilador de QML.
  - Validación completa con `qmllint` sobre el 100% de los archivos QML del sistema resultando en 0 errores.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Corrección de parseo de color en `island/IdeInspectorCard.qml`:
  - Se sustituyeron las cadenas de color tipo CSS `rgba(...)` por formatos hexadecimales nativos de QML (`#261414` y `#142618`), resolviendo el error `Invalid property assignment: color expected`.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Implementación del Visor de Código en Vivo (`LiveCodeInspector` §13) y Mecánicas Avanzadas (§14):
  - §13.1 Micro-Ticker de 2 Líneas (`COMPACT_CODE_TICKER` — 380 × 68 px, `island/CodeTickerCard.qml`):
    - Activación en vivo con `PreToolUse`/`PostToolUse` de `Read`/`Edit`. Muestra avatar, proyecto, agente, herramienta, ruta de archivo y 2 líneas de código con números de línea.
    - Clic en el recuadro o pulsar `Espacio` transiciona a Nivel 2.
  - §13.2 Inspector IDE en Vivo con Checklist Lateral (`EXPANDED_IDE_VIEW` — 580 × 250 px, `island/IdeInspectorCard.qml`):
    - Columna izquierda de 130px: avatar `Companion`, proyecto, agente y checklist de 4 pasos del turno (`[✓]` completado, `[●]` pulsante activo, `[·]` pendiente).
    - Columna derecha: visor de código con animación typewriter (12ms/carácter en `+` con cursor `█`), líneas eliminadas `-` instantáneas en rojo, números de línea en columna de 28px, y sub-caja de terminal Bash runner de 48px con parseo de estados `PASSED`/`FAILED`.
    - Botón `[ ▲ MINIMIZE ]` y tecla `Espacio` para replegar a Nivel 1.
  - Integración en Tab 5 (`island/tabs/AgentTab.qml`):
    - Sub-vista `02 // TELEMETRÍA & DIFFS`: botón `[ 󰘐 VER IDE CÓDIGO ]` / `[ 󰆍 VER HISTORIAL ]` para embeber el `IdeInspectorCard` completo en el Dashboard.
    - Sub-vista `01 // CHAT RÁPIDO`: botón `[ + VENTANA ]` para capturar e inyectar automáticamente la ventana activa de Hyprland (`hyprctl activewindow -j`).
  - §14.2 Micro-Matriz 2x2 en Waybar (`island/IslandBar.qml`):
    - Grilla táctica de 10×10px con 4 bloques de 4×4px (Spotify, Agente/Permiso, Notificaciones, Sistema) en el extremo derecho del HUD.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Reestructuración completa de la pestaña 05 // AGENT (Dashboard):
  - Retiro definitivo de elementos obsoletos/decorativos ("ENTRATI", botón estático "FOCUS KITTY", "RST").
  - Integración nativa de 3 sub-vistas funcionales:
    - `01 // CHAT RÁPIDO`: Chat de streaming directo con CLI (`claude -p` / `gemini -p`), cursor de bloque táctico `█`, selector de agente, campo de consulta rápida y botones de copia/limpieza.
    - `02 // TELEMETRÍA & DIFFS`: Estado de actividad en vivo, aprobación directa de permisos en la pestaña con matriz de 4 botones (`Deny`, `Terminal`, `Allow`, `Always`), historial de eventos y listado acumulativo de archivos modificados en la sesión.
    - `03 // AJUSTES & HOOKS`: Estado del hook `pom2-hook`, configuración de los 4 agentes (Claude Code, Gemini CLI, OpenCode, Codex), previsualización del diff del archivo de configuración antes de escribir, y botón para instalar en todos los agentes.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Corrección del cierre de la previsualización al salir del preview de la Isla:
  - Causa identificada: El `HoverHandler` en `hitbox` (`Island.qml`) solo capturaba `if (hovered)` sin `else`, dejando `islandHovered` clavado en `true` indefinidamente en `Fsm`, impidiendo que `checkCollapse()` ejecutara el cierre.
  - Solución: Se eliminó el `hitbox` redundante y se asignó `mask: Region { item: (shell.height > 0) ? shell : null }`. Se conserva únicamente el `HoverHandler` nativo de `shell` que reporta bidireccionalmente `hovered` a `Fsm`. Se ajustó el grace period a 280ms en `services/Fsm.qml` para una retracción ágil y limpia sin quedarse atascado.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Implementación completa de la lógica faltante de POM2_Isla_Spec_v2 (§9 a §12):
  - §9 (Respuestas bidireccionales y permisos):
    - `services/AgentBridge.qml`: Reglas en memoria `sessionRules` para auto-aprobación en `<1ms` en "Always", fallback a terminal con foco de PID/Kitty, soporte canónico para `AskUserQuestion` con `answerQuestion(reqId, answers)` e inyección de `updatedInput`, y extracción en segundo plano de transcripciones de `Stop`.
    - `island/PermissionCard.qml`: Matriz completa de 4 botones (`Deny`, `Terminal`, `Allow`, `Always`), toggle `[▾ DIFF]`, advertencia `[ ! HIGH RISK ]` y retardo anti-reflejo de 800ms.
    - `island/QuestionCard.qml` (`EXPANDED_QUESTION`, 480x168 px): Cuestionario interactivo con teclas 1-4, checkboxes y opciones `[ Reply in terminal (T) ]` / `[ Submit (⏎) ]`.
    - `scripts/pom2-transcript-tail.py`: Extractor asíncrono del último mensaje del asistente desde `transcript.jsonl`.
    - `scripts/pom2-hook`: Soporte de `AskUserQuestion`, paso de `transcript_path` en `Stop`, y retorno de `"ask"` en redirección a terminal.
  - §10 (Motor de previsualizaciones en vivo):
    - `island/DiffPreviewCard.qml` (`EXPANDED_DIFF_PREVIEW`, 540x260 px): Visor de diffs sintéticos en memoria sin tocar disco previo a aprobación, columna de 28px para números de línea, adiciones verdes y supresiones rojas.
    - Analizador léxico de comandos Bash en `AgentBridge.analyzeBashRisk`: Detección de `rm -rf`, `sudo`, `--force`, `mkfs`, `dd` y división automática de comandos multilínea/pipes.
    - `island/DropCard.qml` (`EXPANDED_DROP`, 420x130 px): Previsualización de archivos arrastrados con miniatura de imágenes o primeras 5 líneas de logs/código y caja rápida de prompt. Integrado con `DropArea` tanto en `Island.qml` como en `IslandBar.qml`.
  - §11 (Puente de chat integrado y streaming):
    - `island/ChatCard.qml` (`EXPANDED_CHAT`, 520x240 px): Renderizado de streaming de tokens con cursor de bloque parpadeante `█` en verde acento (`#6abf74`) y botones `[ Copy ]` y `[ Run in terminal ]`.
  - §12 (Tabla de estados maestra de FSM):
    - `services/Fsm.qml` y `island/Island.qml`: 10 estados con dimensiones, bordes y prioridades estrictas según la tabla maestra (§12).
  - Pestaña de Agentes (`05 // AGENT`, `island/tabs/AgentTab.qml`):
    - Sub-vista de Telemetría con registro de llamadas, archivos modificados y detalle en vivo.
    - Sub-vista de Ajustes // Hooks según §9.2: Detección dinámica de `pom2-hook` y agentes (`Claude Code`, `Gemini CLI`, `OpenCode`, `Codex`), diff preview syntax-colored antes de escribir (`scripts/pom2-hook-install --preview`), botones `[ Cancel ]` y `[ Confirm write ]`, e instalación en todos los agentes.
  - Waybar central ([IslandBar.qml](file:///home/emn/.config/quickshell/island/IslandBar.qml)): HUD táctico militar POM-2 permanente, libre de toasts y notificaciones (delegadas exclusivamente a la Isla), con hover de 150ms para previsualización notch y clic para Dashboard.
  - SIN CONFIRMAR por el usuario.
- 2026-11-04: Ajuste de dimensiones y márgenes de la Isla POM-2:
  - Posición física en `margins.top: 0` conservada intacta.
  - Dimensiones optimizadas con respiro táctico:
    - `DASHBOARD`: 500x348 px (100 px por pestaña, márgenes internos de 10 px y 8 px superior en contenedor modular).
    - `EXPANDED_SPLIT_ACTIVITY`: 576x124 px (alineación exacta para el panel de 316 px + divisor + 218 px de píldoras).
    - `NOTIF_POPUP`: 440x98 px (convertido a `Item` para evitar duplicidad de bordes exteriores).
    - `EXPANDED_PERMISSION`: 480x112 px.
    - `SUMMARY_STOP`: 460x100 px.
  - Waybar central ([IslandBar.qml](file:///home/emn/.config/quickshell/island/IslandBar.qml)) 100% limpio: únicamente el HUD táctico permanente, sin toasts; notificaciones delegadas exclusivamente a la Isla. SIN CONFIRMAR por el usuario.
- 2026-11-04: Finalización de componentes de `POM2_Isla_Spec_v2`: `services/SysStats.qml` singleton reactivo, `island/Companion.qml` procedural con física de squash/salto en `SummaryCard` y `PermissionCard`, `components/SessionTabs.qml` para arbitraje de múltiples agentes, `scripts/pom2-hook` con fail-open e IPC retenido, `scripts/pom2-hook-install` con diff de seguridad para Claude/Gemini, y `island/tabs/AgentTab.qml` enlazado reactivamente a `AgentBridge`. SIN CONFIRMAR por el usuario.
- 2026-11-04: Limpieza en pestaña `01 // DASH` (`island/tabs/DashTab.qml`): retiro definitivo de la tarjeta duplicada de bandeja de notificaciones (la gestión completa reside en `04 // NOTIF`). Redistribución de la columna derecha a ancho completo con tarjeta de clima y grid 2x2 de sesión táctica (SUSPEND, LOCK, REBOOT, SHUTDOWN). SIN CONFIRMAR por el usuario.
- 2026-11-04: Fusión rasante de la Isla POM-2 (Opción 2): `island/IslandBar.qml` en la barra a 26px (`centralBay`) con `Eye.qml`, telemetría `AgentBridge`, medios `Mpris` y notificaciones `Notifs`. `island/Island.qml` con techo abierto (sin borde superior), fondo `Theme.surface` y `height: 0` en `COMPACT` eliminando el descolgado inferior en reposo. Sincronización milimétrica de `waybarContour` con `hangingIsland.currentShellWidth`. SIN CONFIRMAR por el usuario.
- 2026-11-03: Implementación de POM2_Isla_Spec_v2:
  - Fase 0 (Limpieza base): Tokens canónicos en `Theme.qml` (`danger: "#b85c5c"`, `fontPointSize: 11`), punto de entrada `shell.qml` con symlink `Shell.qml`, registro de singletons `Theme` y `Notifs` en `qmldir`, `Battery.qml` migrado a `Theme.danger`, y estructura modular `bar/`, `island/`, `components/`, `services/`.
  - Fase 1 (Servicio de notificaciones integrado): `swaync.service` detenido y enmascarado, `exec-onece = swaync` desactivado en `hyprland.conf`, `services/Notifs.qml` con `NotificationServer` propio de Quickshell (posesión activa de `org.freedesktop.Notifications`, persistencia en `~/.local/state/pom2/notifs.json`), y `bar/NotifIndicator.qml` reactivo sin llamadas a subprocesos.
  - Fase 2 (Esqueleto de la Isla): `island/Eye.qml` creado con glifos `\uf06e`/`\uf070` y estados cromáticos; `components/SegBar.qml` y `components/Ring.qml` preparados. SIN CONFIRMAR visualmente por el usuario.
- POM-2 Unified Island & Agent Telemetry: Backend de hooks de Antigravity en `~/.local/bin/pom2-agy-hook` y `hooks.json`, Isla central unificada (`DashboardIsland.qml`) con ranura modular de avatar del Ojo de Entrati (Warframe), rotación a 4s entre Spotify y el ticker de herramientas del agente, badge/toast de notificaciones SwayNC integradas, retiro de `Notifications` de `barRight` en `Shell.qml`, y pestaña `04 // AGENT` en `Dashboard.qml` con telemetría de sesión en vivo, registro de pasos recientes y botones tácticos para enfocar Kitty (`hyprctl dispatch focuswindow`) y abrir SwayNC. SIN CONFIRMAR visualmente por el usuario.
- Dashboard Notch: contorno exterior unificado como una sola línea pura continua en Theme.border (sin ninguna esquina iluminada/accent en el perímetro exterior de la barra ni del notch). Los módulos y tarjetas internos conservan sus esquinas tácticas. SIN CONFIRMAR por el usuario.
- Dashboard central: Pestaña 03 MEDIA con Spotify interactivo (carátula, artista/pista, barra de progreso con *seek* interactivo al clic y botón para lanzar Spotify si está cerrado). Controles vinculados reactivamente a `Quickshell.Services.Mpris` con procesos desacoplados para evitar bloqueos. SIN CONFIRMAR por el usuario.
- TacticalSpectrum.qml: Visualizador táctico retro de audio de 16 bandas conectado a `cava` (PipeWire) con símbolos nativos de teclado (`#`, `%`, `*`, `+`, `=`, `-`, `:`, `.`) en lugar de barras, variación cromática militar (verde base, ámbar medio, rojo pico) y reubicado arriba de la barra de progreso. SIN CONFIRMAR visualmente por el usuario.
- Barra superior: Entrada central al Dashboard renderizada exclusivamente como texto táctico interactivo (`󰍛 POM-2 // HUD` / `󰓇 Artista - Pista`), sin cajas ni contornos, y despliegue del popup centrado en pantalla. SIN CONFIRMAR visualmente por el usuario.
- Dashboard táctico POM-2: Pestañas 02 // PERF (telemetría real de CPU, RAM, CPU Temp y GPU Temp vía `system_telemetry.py`) y 03 // MEDIA (control interactivo de Spotify/MPRIS2 vía `media_telemetry.py` con carátula, track/artista, barra progresiva y botones Prev/Play-Pause/Next funcionales). SIN CONFIRMAR visualmente por el usuario.
- Dashboard táctico POM-2: Pestaña DASH refinada sin slider de volumen (solo brillo vertical sincronizado y 4 botones tácticos de sesión), contornos 100% cuadrados (`radius: 0`) con esquinas iluminadas (1px). SIN CONFIRMAR visualmente por el usuario.
- TacticalRing.qml: diseño 100% cuadrado (`radius: 0`), 4 esquinas tácticas iluminadas, corrección de alcance de variables y repintado reactivo a `activeColor`/`warnColor`. SIN CONFIRMAR visualmente por el usuario.
- VolumePopup.qml y NetworkPopup.qml: notch táctico continuo aplicado (perímetro exterior continuo en Theme.border sin esquinas iluminadas, techo abierto fusionado con la barra en Theme.surface, eliminación de slideTranslate y retención de esquinas tácticas en tarjetas internas). SIN CONFIRMAR visualmente por el usuario.
- VolumePopup: speakers + micrófono con slider custom y mute. SIN CONFIRMAR.
- Glifos de iconos adivinados (ver QUICKSHELL_NOTES.md).
- Observación de crashes: pendiente ~1 semana de uso normal tras el fix del WiFi.

## Pendientes (por prioridad)
1. Fusión de la barra (Waybar/Quickshell) con los demás popups ([VolumePopup.qml](file:///home/emn/.config/quickshell/modules/popups/VolumePopup.qml) y [NetworkPopup.qml](file:///home/emn/.config/quickshell/modules/popups/NetworkPopup.qml)).
2. Confirmar/ajustar NetworkPopup y VolumePopup.
3. Bluetooth: separar en BluetoothPopup dedicado y/o módulo en la barra.
4. Simplificar Notifications.qml (hoy usa swaync-client).
6. Kvantum + esquema de color de Plasma para que System Settings combine con POM-2 (tema base plano, radio 8px, sin sombras, `[Palette]` POM-2).
7. Repo dotfiles: carpeta quickshell sincronizada y commiteada (push pendiente cuando el usuario lo solicite).
8. Autostart de `qs` en hyprland.conf (verificar cómo se lanza).
9. Discord permanente vía `.desktop` (`--disable-gpu --disable-gpu-sandbox --no-sandbox`).
10. Bajo prioridad: blur/opacidad kitty, cava, hyprlock (o `WlSessionLock`), yazi, swayosd, volumen BT que se resetea a 76%, gesto 3 dedos abajo.

## Si persisten los resets
- Revisar `journalctl -b -1 -p err` (buscar `dpk calibration`).
- Probar `pcie_aspm=off` en los parámetros de arranque.
- Cambiar de distro NO se espera que lo resuelva (es driver/kernel).

## Changelog
- 2026-10-15: skill creado a partir del contexto v3 del proyecto.
- 2026-10-15: Auditoría y corrección de diseño POM-2: Theme.red agregado, bordes verdes unificados en NetworkPopup y Battery.qml usando Theme.red.
- 2026-10-15: Fix en NetworkPopup.qml: delimitación de textos para evitar sobreposición con el botón Desconectar y márgenes/recorte para no tapar el contorno del popup.
- 2026-10-15: Prototipo de slider retro táctico por segmentos VU-meter en salidas de audio (VolumePopup.qml).
- 2026-10-15: Botón de agarre táctico con indicador `>` añadido sobre la barra segmentada en VolumePopup.qml.
- 2026-10-15: Sliders retro tácticos (segmentos + agarre '>') unificados en todas las salidas y aplicaciones de VolumePopup.qml.
- 2026-10-15: Rediseño de pestañas en VolumePopup.qml con indicador inferior animado (underline tipo Workspace).
- 2026-10-22: Unificación de alturas a 26px (Network), fuente base 12px (Clock) y retiro de espacios en Battery.
- 2026-10-22: Optimización de subprocesos: llamadas directas a swaync-client sin bash y polling espaciado a 2.5s con refresco reactivo.
- 2026-10-22: Creación de TacticalSlider.qml y modularización en VolumePopup.qml (reducción de duplicidad y mantenimiento limpio).
- 2026-10-22: NetworkPopup con deduplicación de SSIDs (mejor señal por nombre) y blindaje al desconectar.
- 2026-10-22: Esqueleto de Dashboard.qml creado (DASH con brillo vertical y sesión, PERF con 4 anillos, MEDIA para Spotify) y enlazado a Shell.qml.
- 2026-10-23: Unificación completa del diseño táctico HUD militar POM-2 (100% contornos cuadrados `radius: 0` y esquinas iluminadas en 1px) en `VolumePopup.qml` y `TacticalRing.qml`. Retiro definitivo del slider de volumen en `Dashboard.qml` DASH (mantenido solo brillo y sesión táctica).
- 2026-10-23: Rediseño táctico militar completo de `NetworkPopup.qml`: separación y tarjeta destacada de red conectada (sin colisiones en esquinas), pestañas con underline animado tipo Workspace (`01 // REDES`, `02 // ESTADO`), header militar `[NET // WLAN0]` con estado de escaneo activo, y telemetría de red en tiempo real vía `network_telemetry.py`.
- 2026-10-23: Corrección del posicionamiento y desbordes de botones en `NetworkPopup.qml`: eliminación de `Row` con `Layout.fillWidth` erróneo y cambio a anclajes directos (`anchors.right: parent.right`, margen 8px) en `refreshBtn`, `disconnectBtn` y `actionBtn` / `rightSlot`.
- 2026-10-23: Integración de telemetría de Clima (`weatherCard`) en Dashboard 01 y reubicación de `Workspace.qml` en la barra superior junto al reloj.
- 2026-10-23: Workspace.qml dinámico con expansión en hover mostrando glifos de apps activas (`hyprctl clients -j`) y colapso animado de los workspaces inactivos.
- 2026-10-23: Fix crítico en Dashboard pestaña 01: corrección estructural del cierre de `TacticalVerticalSlider`, aislamiento del panel derecho y reajuste del grid 2x2 de energía y tarjeta de clima, eliminando toda sobreposición y amontonamiento en esquinas.
- 2026-10-23: Rediseño táctico de `TacticalSlider.qml` horizontal para unificarlo con `TacticalVerticalSlider.qml`: retiro del botón con texto `>`, implementación de retícula HUD con corchetes iluminados `[ | ]`, bloques segmentados consistentes (`#0d180f`, bordes `#132416`), y soporte de rueda de ratón (onWheel).
- 2026-10-23: Variación cromática de 3 niveles por intensidad en sliders de volumen y popup: Verde (`Theme.accent`) para niveles seguros (<= 85%), Ámbar (`Theme.amber`) para alta ganancia (85% a 125%), y Rojo (`Theme.red`) para overdrive extremo (> 125% hasta 150%). Retícula `[ | ]`, bloques segmentados activos y porcentaje numérico adaptados dinámicamente.
- 2026-10-23: Implementación funcional completa del Dashboard: backend ligero `system_telemetry.py` para CPU, RAM y temperaturas (Ryzen 5700U), backend `media_telemetry.py` para Spotify/MPRIS2, integración interactiva en `Dashboard.qml` con timers condicionales y refresco rápido en controles de reproducción.
- 2026-10-29: Dashboard integrado en el centro de la barra superior como texto táctico limpio sin contornos ni corchetes (`󰍛 POM-2 // HUD` o `󰓇 Artista - Pista`). Despliegue del Dashboard centrado en pantalla.
- 2026-10-29: Eliminación definitiva de volumen y toggles de pestaña 01 DASH. Instalación de `cava` y creación de `TacticalSpectrum.qml` (visualizador táctico retro de 16 bandas, bloques cuadrados y variación cromática verde/ámbar/rojo).
- 2026-10-29: Integración completa de Spotify en pestaña 03: carátula, botón `[ ABRIR SPOTIFY ]` cuando está offline, barra de progreso con *seek* interactivo al clic y visualizador de espectro en tiempo real vía CAVA.
- 2026-10-29: Reubicación de TacticalSpectrum arriba de la barra de progreso en pestaña 03 MEDIA. Conversión del visualizador a símbolos nativos de teclado (`#`, `%`, `*`, `+`, `=`, `-`, `:`, `.`) sobre matriz retro militar POM-2.
- 2026-10-29: Corrección de fallos en botones de medios: integración reactiva con `Quickshell.Services.Mpris` (togglePlaying, previous, next) y desacoplamiento de subprocesos (`hyprctl dispatch exec` para Spotify, `seekProc` y `mediaCmdProc`) eliminando bloqueos de interfaz.
- 2026-10-29: Retiro del contorno exterior y esquinas en TacticalSpectrum.qml. Motor de balística dinámica ASCII añadido: espacio superior libre de cuadrícula plana, crestas activas `^`, cuerpo denso y picos flotantes `^` con caída suave por gravedad.
- 2026-10-29: Retiro del texto de cabecera de audio espectro. Calibración de tamaño vertical (74px, fuente 10px en JetBrainsMono) y juego de caracteres variado y vistoso (`!`, `@`, `#`, `$`, `%`, `*`, `(`, `)`, `_`, `+`, `~`, `^`) alternado por columnas.
- 2026-10-29: Corrección de sobreposición en pestaña 03: celdas verticales de TacticalSpectrum encapsuladas a 7px exactos con clip estricto (56px matriz / 62px total), carátula calibrada a 56x56 y márgenes de 10px eliminando cualquier invasión sobre el título o la barra de progreso.
- 2026-10-29: Mutación rítmica continua en TacticalSpectrum.qml: desfase individual por columna (`colShift`), rotación al golpe del ritmo y timer orgánico (120ms) a través del banco `!@#$%*()_+~^`. La línea base inferior ahora varía activamente entre `_`, `=`, `~` y `-` en lugar de ser estática.
- 2026-10-29: Filtrado exclusivo para Spotify en el dashboard de medios (Dashboard.qml), backend (media_telemetry.py) y texto central de la barra (DashboardIsland.qml). Se ignoran navegadores (Firefox/Chrome) y reproductores de video genéricos.
- 2026-10-29: Fusión completa de contorno Waybar-Dashboard: Shell.qml proyecta dinámicamente el contorno táctico inferior (Theme.border) que se abre en la bahía central de 350px, conectando sus esquinas de 90° con los bordes laterales del Dashboard (anclado a ras de root.height). SIN CONFIRMAR visualmente por el usuario.
- 2026-10-30: Refinamiento del Dashboard como notch táctico: retiradas todas las esquinas iluminadas (Theme.accent) del perímetro exterior tanto en la barra como en el Dashboard, logrando una sola línea pura y continua en Theme.border que recorre toda la pantalla y el notch sin interrupciones. Los módulos y tarjetas interiores conservan sus esquinas tácticas POM-2.
- 2026-10-30: Unificación de notch táctico en todos los popups (VolumePopup.qml y NetworkPopup.qml): contorno exterior cerrado en Theme.border continuo sin esquinas accent en el perímetro, techo abierto que se fusiona con la barra en Theme.surface, eliminación de saltos verticales (slideTranslate) y conservación de esquinas tácticas en tarjetas, módulos y botones internos.
- 2026-10-30: Implementación completa de POM-2 Unified Island y telemetría de agentes de IA (Antigravity): backend de hooks en `~/.local/bin/pom2-agy-hook` (<7ms de latencia, RAM `/run/user/1000/pom2-agent.json`), registro en `hooks.json`, Isla central (`DashboardIsland.qml`) con ranura de avatar del Ojo de Entrati (Warframe), rotación cíclica de 4s con Spotify, badge y toast de notificaciones integradas (SwayNC), y retiro del widget Notifications del ala derecha en `Shell.qml`.
- 2026-10-30: Reestructuración widescreen del Dashboard táctico (480px ancho × 330px alto) y bahía central en `Shell.qml` (480px):
  - Retiro total del botón de apertura del daemon/panel flotante de SwayNC (`swaync-client -t -sw`).
  - Integración nativa de notificaciones acumuladas generales en `01 // DASH` (`[NOTIF // BANDEJA]` junto a la tarjeta de clima con contador real vía `swaync-client -c` y botón táctico `[ LIMPIAR ]` con `swaync-client -C`).
  - Aislamiento de eventos de agentes en `04 // AGENT` con distribución horizontal widescreen a dos columnas (columna izquierda: Operación actual, target, detalle y botón directo `[ FOCUS KITTY TERMINAL ]`; columna derecha: Registro de eventos de telemetría).
  - Calibración de `TacticalRing.qml` en `02 // PERF` (tarjetas de 224px × 124px) eliminando cualquier desborde vertical.
- 2026-10-30: Centrado matemático perfecto y fusión rasante del Dashboard: superación de la limitación de compositor en `Edges.Bottom` de `xdg_positioner` usando `anchor.window: parentAnchor.QsWindow.window`, `gravity: Edges.Bottom | Edges.Right` y mapeo dinámico en `onAnchoring`. Eliminado desfase horizontal y vertical, empalmando al milímetro con las alas del contorno de la barra.
- 2026-11-04: Dynamic Stealth Island (Opción 1 adaptada): Isla ubicada al borde físico superior (`margins.top: 0` a y=0 en `WlrLayer.Top`). En reposo absoluto (sin interacción ni actividad) la isla se oculta al 100% (`height: 0, visible: false`) y la barra muestra un trigger táctico minimalista de 16px. Al haber interacción o actividad (hover, clic, SUPER+D, Spotify, agente o notificación), la isla emerge suavemente hacia abajo desde el borde superior de la pantalla con resorte. SIN CONFIRMAR por el usuario.
- 2026-11-04: Finalización de componentes de `POM2_Isla_Spec_v2`: `services/SysStats.qml` singleton reactivo, `island/Companion.qml` procedural con física de squash/salto en `SummaryCard` y `PermissionCard`, `components/SessionTabs.qml` para arbitraje de múltiples agentes, `scripts/pom2-hook` con fail-open e IPC retenido, `scripts/pom2-hook-install` con diff de seguridad para Claude/Gemini, y `island/tabs/AgentTab.qml` enlazado reactivamente a `AgentBridge`. SIN CONFIRMAR por el usuario.
- 2026-11-04: Limpieza en pestaña `01 // DASH` (`island/tabs/DashTab.qml`): retiro definitivo de la tarjeta duplicada de bandeja de notificaciones (la gestión completa reside en `04 // NOTIF`). Redistribución de la columna derecha a ancho completo con tarjeta de clima y grid 2x2 de sesión táctica (SUSPEND, LOCK, REBOOT, SHUTDOWN). SIN CONFIRMAR por el usuario.
- 2026-11-04: Fusión rasante de la Isla POM-2 (Opción 2): `island/IslandBar.qml` en la barra a 26px (`centralBay`) con `Eye.qml`, telemetría `AgentBridge`, medios `Mpris` y notificaciones `Notifs`. `island/Island.qml` con techo abierto (sin borde superior), fondo `Theme.surface` y `height: 0` en `COMPACT` eliminando el descolgado inferior en reposo. Sincronización milimétrica de `waybarContour` con `hangingIsland.currentShellWidth`. SIN CONFIRMAR por el usuario.
- 2026-11-04: Implementación de Opción 1 en Hover Preview (Git Repo, Spotify Controls, Cuota 5H, Foco Kitty). Habilitación de cuestionarios `AskUserQuestion` en el notch y acciones/foco por clic en notificaciones `NotifPopup`.
- 2026-11-04: Corrección de solapamiento de textos e iconos en `AgentTab.qml` y tarjetas del visor IDE: desacople de `anchors.right` en `Row`, anclaje delimitado entre badges e información textual y ajuste de márgenes/anchos en listas.
- 2026-11-04: Corrección de errores de carga en Quickshell (`color expected`, `IdeInspectorCard is not a type` y `Unexpected token .` en `Workspace.qml`). Verificación global limpia con `qmllint` en todos los archivos del rice (0 errores).
- 2026-11-03: Implementación de POM2_Isla_Spec_v2: Fase 0 (tokens Theme.danger, fontPointSize: 11, shell.qml como default con symlink Shell.qml, registro de Theme y Notifs en qmldir, carpetas bar/, island/, components/, services/) y Fase 1 (Servicio de notificaciones nativo en Quickshell con NotificationServer en services/Notifs.qml, persistencia en disco, desactivación de swaync, y bar/NotifIndicator.qml reactivo). Eye.qml, SegBar.qml y Ring.qml preparados. SIN CONFIRMAR visualmente por el usuario.
- 2026-11-03: Reemplazo del antiguo Dashboard por la nueva Isla HUD colgante (`island/Island.qml`): retiro del popup antiguo `Dashboard.qml` en `shell.qml`, reubicación del nuevo Dashboard modular dentro de la isla (480x330px a ras de la barra inferior), e integración de auto-compresión al pulsar fuera vía `HyprlandFocusGrab`, cambio de foco en toplevel/workspace y tecla `Escape`. SIN CONFIRMAR por el usuario.
- 2026-11-03: Fase 5 y 6 de POM2_Isla_Spec_v2 (Puente de Agentes e IPC): `services/AgentBridge.qml` activo con `SocketServer` en `/run/user/1000/pom2.sock`, `services/Fsm.qml` con arbitraje y hover sin bucles, `services/Catalog.qml`, `island/PermissionCard.qml` (Allow/Deny/Always), `island/SummaryCard.qml`, `island/ActivitySplit.qml` (ticker + grid 2x2 de píldoras Media/Sistema/Notifs/Clima) y `island/DiffView.qml`. Ejecutable `~/.local/bin/pom2-hook` con fail-open e integración bidireccional en `pom2-agy-hook`. Binds `SUPER+Return` / `SUPER+Escape` / `SUPER+SHIFT+Return` / `SUPER+D` en Hyprland. SIN CONFIRMAR por el usuario.
- 2026-11-05: Reparación del Dashboard Super + D (eliminación de pantalla en blanco/verde por colisión `id: key`, bucles circulares de Positioners en `dashboardView` y `DashTab.qml`, ajuste `margins.top: 26` y remoción de `onActiveToplevelChanged`).
- 2026-11-05: Telemetría en Waybar con verbos de acción limpios en español (`Ejecutando`, `Editando`, `Creando`, `Leyendo`, `Buscando`, `Pensando...` sin emojis ni glifos redundantes), retiro de glifo CPU `󰍛`, reseteo limpio en `Stop`/`idle`, sincronización completa de código/diffs en `AgentBridge.liveCodeSnippet` y previsualización de código con hover interactivo en `ActivitySplit.qml`.
- 2026-11-05: Limpieza de comentarios bajo la regla `/antislop-code` (eliminación de divisores decorativos y narraciones redundantes de IA). Verificación completa con `qmllint` (0 errores).
- 2026-11-05: Alineación y corrección de 8 fallas lógicas contra `POM2_Isla_Spec_v2.md` de mayor a menor peso: protección de seguridad `Always` y guarda de 800 ms en `PermissionCard`, remoción de tarjetas huérfanas en desconexión en `AgentBridge`, soporte multiSelect/is_multi_select y radios en `QuestionCard`, pausa de polling en reposo para `agentJsonSyncTimer`, elevación de prioridad para notificaciones críticas en `Fsm.qml`, y creación del singleton `States.qml` registrado en `qmldir`.
- 2026-11-05: Corrección de inconsistencias en telemetría de lectura/edición (evitado que `PreInvocation` sobrescriba herramientas activas con "pensando" en menos de 50ms; nombres base limpios en Waybar) y persistencia blindada de cuestionarios interactivos `AskUserQuestion` en Island y JSON.
- 2026-11-05: Fusión Total de Notch Biselado POM-2 a y=0 (Shape 6 puntos, chaflán 45°, cabecera 26px integrada, 340x26 en reposo), purgado físico de 2,300+ líneas de código muerto, respaldo en ~/POM2-dots e higiene antislop-ui.
- 2026-11-09: Ajuste dimensional y espacial en Island (antislop-ui / antislop-code):
  - Retiro definitivo del widget `NotifIndicator` del ala derecha en `shell.qml` y eliminación del módulo huérfano `custom/notification` en `/home/emn/.config/waybar/config.jsonc`.
  - Corrección de raíz en preguntas y permisos de Antigravity:
    - Resuelto crash crítico en Quickshell (`Cannot assign to non-existent property "borderColor"` en `SegBar` de `ActivitySplit.qml`) que impedía la carga del componente `Island` en `Shell.qml`.
    - Habilitada la sincronización de `waiting_permission` en `AgentBridge.qml` vía `/tmp/pom2-agent.json`, permitiendo que `PermissionCard.qml` se active aun sin socket activo.
    - Soporte explícito para el evento `PermissionRequest` en `scripts/pom2-agy-hook` para cualquier herramienta (`edit_file`, `write_file`, etc.).
    - Intercepción en `services/Notifs.qml` para evitar que preguntas/permisos se degraden a alertas genéricas con solo `[ DESCARTAR ]`.
  - Rediseño Panorámico Horizontal (`States.qml`, `NotifPopup.qml`, `ActivitySplit.qml`, `SummaryCard.qml`):
    - Aprovechamiento del espacio libre en la barra superior (pantalla 1920x1080) expandiendo a lo largo (520–620 px) y reduciendo la caída vertical a solo 32–60 px bajo la barra (alturas totales de 58–86 px).
    - `NotifPopup.qml` (540x58 px): fila inline fluida con icono lateral, badge de app, summary/body y botón `[ DESCARTAR ]` a la derecha.
    - `ActivitySplit.qml` (620x86 px): purga total de widgets innecesarios de Spotify y Kitty terminal; reemplazados por HUD panorámico táctico con telemetría en vivo y control activo del turno del agente (`[ VER DIFFS ]`, `[ INSPECTOR ]` y `[ DETENER ]`).
    - `SummaryCard.qml` (540x64 px): franja horizontal con botones `[ TERMINAL ]` y `[ OK ]` alineados inline.
    - `QuestionCard.qml` (520 px): adaptado a la anchura panorámica con opciones radio 1-4, Enter y T (Reply in IDE).
  - Auditoría exhaustiva de la carpeta `island/` contra la especificación `POM2_Isla_Spec_v2.md` e higiene `antislop-code`:
    - Incorporación de `EXPANDED_PERMISSION` a `WlrLayershell.keyboardFocus` en `Island.qml`, desbloqueando los atajos de teclado (`Return`, `Esc`, `Ctrl+Return`, `T`, `Space`) que estaban inoperantes.
    - Llamada a `forceActiveFocus()` al tornarse visibles `PermissionCard.qml`, `QuestionCard.qml` y `DiffPreviewCard.qml`.
    - Eliminación de la restricción `&& AgentBridge.isAgentWorking` en `Fsm.qml` para `EXPANDED_IDE_VIEW`, permitiendo abrir el inspector en cualquier momento desde `ActivitySplit`.
    - Soporte en `DiffPreviewCard.qml` y `Fsm.qml` para visualizar diffs de sesión con botón de cierre cuando no hay un permiso pendiente.
    - Purgado de comentarios separadores decorativos (`// ===...===` y `// ──...──`) en `ActivitySplit.qml` e `IdeInspectorCard.qml`.
    - Diagnóstico de componentes inoperantes: `CodeTickerCard.qml` (huérfano al no ser retornado por `Fsm`), `ChatCard.qml` (sin disparador de apertura) y `DropCard.qml` (input sin acción enlazada).
  - Validación global con `qmllint` (0 errores) y paso completo de la suite `scripts/test-qa-e2e.py`.
- 2026-11-09: Unificación HUD Panorámico, Estandarización de Pestañas Tácticas y Ajuste de Márgenes:
  - Estándar de Pestañas POM-2: Reemplazados los botones con glifos/iconos Nerd Font en `IslandBar.qml` por la nomenclatura táctica estandarizada `01 // DASH`, `02 // CODE`, `03 // PERF`, `04 // MEDIA`, `05 // NOTIF`, `06 // PWR` en JetBrainsMono con subrayado reactivo en `Theme.accent`.
  - Rediseño Panorámico a 2 Columnas de `MediaTab.qml`: Reestructurado desde una columna vertical desbordada (208 px) a un módulo de dos columnas con márgenes laterales y verticales equilibrados (12 px):
    - Col 1 (270 px): Carátula 46×46 con esquinas tácticas POM-2, metadatos elididos, tag de estado y controles de transporte inline (`[ 󰒮 ]`, `[ 󰐊/󰏤 ]`, `[ 󰒭 ]`).
    - Col 2 (restante): Espectro CAVA retro `TacticalSpectrum` (56 px) y Seek Bar segmentada de 24 bloques interactivos con tiempos de pista.
  - Corrección de Márgenes y Viewport en `NotifsTab.qml`: Sustituido `Column` sin márgenes pegado a los bordes por contenedor anclado con márgenes tácticos (12 px laterales, 6 px arriba, 8 px abajo), cabecera delimitada (22 px), separador horizontal y lista `Flickable` acotada con estado vacío que no genera scroll fantasma.
  - Resolución del recorte de bordes en Hyprland/Wayland: Elevado `implicitWidth` a 960 px en `island/Island.qml`, eliminando el truncamiento que sufrían los extremos del notch cuando la anchura superaba los 600 px.
  - Dimensiones ergonómicas en `States.qml`: `dash` (720x164 px), `code` (760x190 px), `perf` (700x120 px), `media` (680x154 px), `notifs` (680x160 px), `pwr` (620x100 px), garantizando amplio espacio útil para todos los controles.
  - Validación: `qmllint` limpio con 0 errores y 0 advertencias; `test-qa-e2e.py` con 100% de aserciones aprobadas. SIN CONFIRMAR por el usuario.
- 2026-11-09: Corrección de Bugs en Cuestionarios y Tarjeta de Permisos de la Isla:
  - Altura y visibilidad en `EXPANDED_QUESTION` (`States.qml`): Eliminado el límite rígido de 180 px (`Math.min(180, ...)` que cortaba las opciones 3/4 y el botón `Submit`). Actualizada la fórmula a `Math.min(320, Math.max(180, baseH + opts * 32))` y anchura a 580 px, garantizando la visibilidad completa de todas las opciones y botones de acción.
  - Activación de Permisos Unsandboxed (`pom2-agy-hook`): Corregida la omisión de `bypass` en `PreToolUse`. Comandos ejecutados con `BypassSandbox: true` ahora activan `waiting_permission` de forma bloqueante hacia la Isla, abriendo la tarjeta `PermissionCard.qml` (`[ ALLOW ]`, `[ DENY ]`, `[ ALWAYS ]`) en lugar de quedar enmascarados como `Ejecutando: ...`.
  - Eliminación de Reaparición y Bucle de Preguntas (`AgentBridge.qml`):
    - `syncAgentJsonProc` ahora exige estrictamente `d.active && d.state === "waiting_input"` para cargar preguntas desde el JSON, impidiendo que preguntas respondidas o terminadas se reinserten cada 1000 ms.
    - En `terminal()`, se integró la eliminación inmediata de la petición con `removePendingRequest` y la limpieza síncrona de `/tmp/pom2-agent.json`, evitando que al pulsar `Reply in IDE (T)` la pregunta vuelva a aparecer.
    - En `answerQuestion()`, asegurada la limpieza síncrona de `questions: []` y el foco a la ventana activa de Antigravity.
  - Validación completa con `test-island-functional.py` (10/10 aprobadas) y `test-qa-e2e.py`.
- 2026-11-09: Corrección Integral de Reactividad, Desacople de Layouts y Handshake de Permisos en la Isla POM-2:
  - Reactividad de `stateName` en `Island.qml`: Sustituida la llamada opaca a `Fsm.getActiveState(dashboardVisible)` por una propiedad enlazada directamente a todas las dependencias reactivas (`AgentBridge.currentQuestion`, `AgentBridge.currentRequest`, `Notifs.activePopup`, `Fsm.isHovered`, etc.). El cambio a `EXPANDED_QUESTION` (240–360 px) y `EXPANDED_PERMISSION` (185–230 px) ahora ocurre instantáneamente.
  - Desacople y Márgenes de Seguridad en Chamfers (`QuestionCard.qml` y `PermissionCard.qml`):
    - Botoneras fijadas rígidamente a `parent.bottom` con `anchors.bottomMargin: 4` y `anchors.rightMargin: 12`, evitando que `[ Submit ]` y `[ Allow ]` colisionen con los chaflanes a 45° del notch.
    - Contenedores de opciones y comandos anclados de forma acotada entre la cabecera y la botonera inferior, eliminando desbordamientos y recortes de botones por `clip: true`.
  - Eliminación de Bloqueo Permanente en Solicitudes Repetidas (`AgentBridge.qml`): Generación de identificadores únicos para `permId` y `qId` (`call_count` + `last_updated`), permitiendo volver a solicitar aprobación para comandos idénticos (ej. `uname -r`), y vaciado de `handledRequestIds = []` al transicionar a `idle`.
  - Enrutamiento Dinámico de Socket en `pom2-sendkey.py`: Detección en vivo de la instancia activa de Hyprland en `/run/user/<uid>/hypr` por mtime antes de invocar `hyprctl dispatch focuswindow`, eliminando el fallo `Couldn't connect`.
  - Flujo No Bloqueante en `pom2-agy-hook`: Retorno inmediato de `force_ask` en <5ms para comandos con elevación o destructivos, coordinando la presentación simultánea del diálogo en el IDE y la tarjeta interactiva de la Isla.
  - Validación: Suite integral `test-island-functional.py` ejecutada con 11/11 pruebas aprobadas (0 errores). Pruebas interactivas en vivo completadas con éxito (cuestionario respondido y permiso ejecutado sin saltos).
- 2026-11-11: Diferenciación de Hooks CLI vs IDE y Resolución del Handshake de Permisos/Cuestionarios:
  - Causa raíz identificada:
    1. En el IDE de Antigravity (Electron/VSCode), los cuestionarios interactivos (`ask_question`) se renderizan dentro de un iframe/webview en el panel de chat. La inyección de teclas sintéticas en bruto del teclado (`KEY_1`, `KEY_ENTER` vía `/dev/uinput`) al enfocar la ventana principal `antigravity-ide` no impactaba el webview y se inyectaba en el editor Monaco o se perdía.
    2. Las solicitudes de confirmación (`PermissionRequest`) en `pom2-agy-hook` enviaban `blocking=False` y desconectaban el socket UNIX de inmediato. Quickshell interpretaba la desconexión como cancelación de la solicitud y retiraba la tarjeta de la Isla en <1ms, volviendo a estado compacto ("en allow no manda el pop").
    3. Al transicionar a `idle`, `AgentBridge.qml` borraba la lista `handledRequestIds = []`, haciendo que los cuestionarios o solicitudes pendientes o derivadas a terminal resucitaran en bucle cada 1000ms.
  - Solución técnica implementada:
    1. **Detección precisa de superficie (CLI vs IDE)** en `pom2-agy-hook` evaluando `transcriptPath` (`antigravity-cli` vs `antigravity-ide`) y variables de entorno del host (`ANTIGRAVITY_VSCODE_HOST`, `VSCODE_PID`). Notificación del campo `"surface"` a Quickshell.
    2. **Handshake síncrono y bloqueante de permisos en la Isla**: `pom2-agy-hook` utiliza ahora `blocking=True` con timeout de 25s para `PermissionRequest` (comandos destructivos, bypass sandbox y rutas fuera de workspace). La Isla despliega `PermissionCard.qml`; si el usuario pulsa `[ Allow ]`, la Isla responde directamente al hook con `decision: "allow"`, ejecutando la herramienta de inmediato sin desplegar diálogos bloqueantes en el IDE. Si pulsa `[ IDE (T) ]`, el hook retorna `force_ask` y transfiere el control al IDE.
    3. **Diferenciación de `QuestionCard.qml`**: Cuando `surface === "ide"`, la Isla actúa como HUD complementario que muestra la pregunta y opciones, advierte que el cuestionario interactivo está activo en el chat del IDE y ofrece el botón `[ 󰆍 Abrir Chat IDE (⏎) ]` (que enfoca el IDE y marca la solicitud como manejada) y `[ Descartar (Esc) ]`. Cuando `surface === "cli"`, mantiene los radio-botones interactivos y el envío numérico para el terminal.
    4. **Persistencia de `handledRequestIds`**: Eliminado el vaciado prematuro en `syncAgentJsonCollector`, evitando resurrección de tarjetas ya resueltas.
    5. **Protección de socket en `AgentBridge.qml`**: `onConnectionStateChanged` preserva solicitudes activas de permisos y preguntas durante la interacción del usuario.
  - Validación: Suite `test-island-functional.py` actualizada con 13/13 pruebas aprobadas (0 errores de compilación `qmllint`, 0 advertencias, higiene antislop 100%).
- 2026-11-12: Corrección de Interacciones de Permiso y Cuestionarios (CLI vs Antigravity IDE):
  - Diferencias identificadas respecto a Claude Code: Claude usa `PermissionRequest` con `updatedInput` enriquecido para responder desde el hook; Antigravity solo implementa `PreToolUse` con decisiones planas (`allow`, `deny`, `ask`, `force_ask`) y `ask_question` es una herramienta interactiva del cliente.
  - Corrección de Timeout Global: Elevado `timeout: 120` en `~/.gemini/config/hooks.json` (estaba en 2s, causando que Antigravity matara el hook antes de que el usuario pudiera decidir en la Isla).
  - Eliminación de Inyección de Teclas Fantasma (`services/AgentBridge.qml`): Removida la llamada a `pom2-sendkey.py` en `allow()`, `always()` y `deny()`. El hook ya entrega la decisión limpia vía socket al agente, evitando que se escribieran '1', '2' o 'Esc' en el código fuente.
  - Enrutamiento de Foco y Teclas (`scripts/pom2-sendkey.py`): Soporte de `--surface cli|ide`. En modo CLI enfoca Kitty o el PID del terminal; en modo IDE enfoca Antigravity sin enviar pulsaciones destructivas.
  - Resolución de Crash por Imports en Quickshell (`services/AgentBridge.qml`): Añadidos `import ".."` e `import "."`, eliminando el error en ejecución `ReferenceError: Fsm is not defined`.
  - Estabilización de Ciclo de Vida y Detección de Superficie (`scripts/pom2-agy-hook`): Corregido `get_surface` para clasificar correctamente CLI cuando no existen variables de VSCode/IDE, y estabilizado `question_id` para evitar recreación de solicitudes.
  - Unificación de Selección de Opciones (`island/QuestionCard.qml`): Teclas 1 a 4 habilitadas para previsualizar y marcar opciones en ambas superficies; envío de opción al terminal Kitty en CLI, y copia al portapapeles con foco limpio en Antigravity IDE.
  - Validación de sintaxis: `qmllint` con 0 errores y compilación Python limpia. SIN CONFIRMAR por el usuario.
- 2026-11-30: Optimización de RAM en `island/Island.qml` mediante `Loader` bajo demanda (reducción a `175.4 MB PSS` en frío, corregido `NotificationUrgency` import), limpieza de `hyprbars-auto.sh` en `hyprland.conf` y `hyprland.lua`, y reescritura de autoría git en `~/POM2-dots` a `emangonza`. SIN CONFIRMAR por el usuario.
- 2026-11-30: Auditoría completa implementada (12/12 hallazgos): fix inyección WiFi, regex destructiva (`dd`/`mkfs`/`>/dev/*`), polling cero en `AgentBridge`/`Workspace`/`Volume`, `DropCard`->`ChatCard`, `TacticalCorners.qml`, rutas portables sin `/home/emn` y purgado de 12 archivos muertos (~3,100 líneas). 14/14 tests y `qs log` 0 warnings. SIN CONFIRMAR por el usuario.
- 2026-11-30: Auditoría y fixes Bluetooth en `VolumePopup.qml`, `audio_ctl.py` (DBus único `busctl`, errores JSON, PID de escaneo), retiro de `bt-autoswitch.sh`, y fix SPA-JSON + `bluez5.enable-hw-volume = false` en WirePlumber. SIN CONFIRMAR por el usuario.




