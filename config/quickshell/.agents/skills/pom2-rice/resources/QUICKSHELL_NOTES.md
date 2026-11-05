# Notas Quickshell / QML (lecciones ya pagadas)

Leer antes de escribir o modificar QML. Agregar aquí cada trampa nueva.

## Layout
- `Row` NO tiene `verticalItemAlignment` (eso es de `Grid`). Para centrar: wrapper `Item` con el `Row` adentro y `anchors.verticalCenter: parent.verticalCenter` en el `Row`; o usar `RowLayout` (`import QtQuick.Layouts`).
- Dentro de un `Row` los hijos NO pueden usar `anchors.left/right/horizontalCenter/fill/centerIn` (el Row deja de funcionar). Por eso cada módulo es `Item` wrapper > `Row` + `MouseArea` hermano.
- No fijar `height` rígido en el Row interno si el texto es más chico: queda pegado arriba. Preferir `implicitWidth/implicitHeight` del contenido.

## IpcHandler (Quickshell.Io v0.3.x)
- Para recibir llamadas de `qs ipc call <target> <function> [args...]`, definir la función directamente dentro de `IpcHandler`:
  ```qml
  IpcHandler {
      target: "island"
      function toggle() { ... }
  }
  ```
- No usar `signal` para comandos IPC: `qs ipc call` busca métodos/funciones invocables en el objeto `IpcHandler`.

## NotificationServer (Quickshell.Services.Notifications v0.3.x)
- Para capturar la señal `notification(Notification notification)`, usar `Connections { target: server; function onNotification(n) { ... } }`. El handler inline `onNotification: (n) => { ... }` dentro de `NotificationServer` no siempre es despachado por el runtime.
- Marcar `notif.tracked = true` para retener la notificación en memoria y permitir que el usuario invoque acciones o la cierre con `notif.dismiss()`.
- Un solo proceso puede poseer `org.freedesktop.Notifications`. Detener y enmascarar `swaync.service` (`systemctl --user mask swaync.service`) para evitar colisiones.

## Imports y tipos
- Propiedades booleanas en QML: Evitar nombrar propiedades que comiencen con `is` (como `isWarning`), ya que el generador de señales de Qt genera `isWarningChanged` y los manejadores directos como `onIsWarningChanged` fallan en el parser de QML. Usar nombres sin prefijo como `warning` o `active`, y gestionar reactividad con `Connections`.
- Los handlers de señal `on<Property>Changed` deben colocarse directamente en el elemento que declara la propiedad o mediante `Connections`; asignarlos en un Item hijo sin dicha propiedad rompe la carga con "Cannot assign to non-existent property".
- Propiedades calculadas en elementos anidados (ej. `cornerColor` para esquinas iluminadas): referenciarlas siempre calificadas con el `id` del contenedor padre (`cardId.cornerColor`) o declararlas en el Item raíz; el acceso no calificado puede arrojar `ReferenceError` al instanciarse en cascada.
- Quickshell tiene hot-reload automático al guardar archivos QML: no matar ni reiniciar el proceso (`killall quickshell`) innecesariamente.
- Todo archivo QML necesita `import QtQuick`; si falta sale el error engañoso "Text is not a type".
- `Theme.qml` es `pragma Singleton` y requiere `qmldir` (`singleton Theme 1.0 Theme.qml`). Desde `modules/bar/` se importa con `import "../.."`.
- Subcarpetas se importan por ruta: `import "../popups"`, `import "tabs"`. Para que un componente dentro de un subdirectorio (ej. `island/tabs/AgentTab.qml`) acceda a tipos en su directorio padre (ej. `island/IdeInspectorCard.qml`), DEBE declarar explícitamente `import ".."`.
- Parsing de color en QML: No usar sintaxis CSS como `"rgba(184, 92, 92, 0.15)"` en propiedades de tipo `color`. QML espera formato hexadecimal `#AARRGGBB` (ej. `#261414` o `#142618`) o la función `Qt.rgba(r, g, b, a)`. Si se usa string CSS `rgba(...)`, Qt arroja error de runtime `Invalid property assignment: color expected`.
- Operador Optional Chaining (`?.`): En bindings directos de propiedades en QML, el operador `?.` (ej. `Hyprland.focusedWorkspace?.id`) es rechazado por el parser de `qmllint` / QML engine con `Unexpected token '.'`. Usar siempre ternario seguro: `(obj ? obj.prop : fallback)`.
- `Process` y `StdioCollector` requieren `import Quickshell.Io`.
- Un `Process` que ejecuta una aplicación GUI que no sale inmediatamente (como `spotify-launcher`) queda con `running = true`, lo que causa que llamadas subsiguientes a `exec()` se descarten o congelen los demás botones. Para lanzar apps de escritorio, usar `hyprctl dispatch exec <app>` o instancias dedicadas de `Process`.
- Control de medios (MPRIS): Usar `import Quickshell.Services.Mpris` (`activePlayer.togglePlaying()`, `activePlayer.previous()`, `activePlayer.next()`) en lugar de invocar `playerctl` en subprocesos para respuesta reactiva instantánea sin bloqueos de proceso.
- `QtQuick.Controls Slider` puede no estilizar bien: se prefiere slider custom (Rectangle + MouseArea).

## PopupWindow
- Usar `implicitWidth`/`implicitHeight` (`width`/`height` está deprecado).
- Fusión visual y centrado exacto con la barra (`PanelWindow`): Hyprland/wlroots tiene mal soporte para `Edges.Bottom` centrado en `xdg_positioner` (gravedad por defecto a la derecha desplaza el popup). El método oficial y robusto de Quickshell es usar `anchor.window: parentAnchor ? parentAnchor.QsWindow.window : null`, `anchor.gravity: Edges.Bottom | Edges.Right`, `anchor.adjustment: PopupAdjustment.None` y en `anchor.onAnchoring`: mapear la posición con `const pos = parentAnchor.QsWindow.contentItem.mapFromItem(parentAnchor, Math.round((parentAnchor.width - popup.implicitWidth) / 2), parentAnchor.height); anchor.rect.x = pos.x; anchor.rect.y = pos.y;`. Esto garantiza cero desfase vertical, centrado milimétrico y coincidencia perfecta con el corte del contorno en la barra.
- Fusión táctica con techo abierto y alas dinámicas: Para que un panel layer-shell colgante empalme sin costuras ni líneas divisorias con la barra de 26px, usar `margins.top: 0` anclado a la parte superior física de la pantalla. En reposo la isla tiene `height: 0` (100% invisible con `mask: null`), permitiendo que la barra conserve su borde inferior continuo. Al activarse o expandirse, la cabecera o pestañas ocupan la franja de 0 a 26px (nivel barra), mientras que el cuerpo desciende desde y=26 en adelante. En la barra (`shell.qml`), proyectar las alas del borde inferior dinámicamente ligadas al notch (`width: Math.max(0, Math.round((root.width - hangingIsland.currentShellWidth) / 2) + 1)`), conectando a 90 grados con los bordes laterales del notch.
- Un archivo pisado por otro (ej. contenido de un Tab dentro de un Popup) rompe con "non-existent property parentAnchor": verificar que cada popup tenga `PopupWindow` + `parentAnchor`.
- Contenedor con esquinas redondeadas: poner `clip: true` en el `Rectangle` contenedor para evitar que los fondos de los delegates desborden el borde redondeado exterior.
- En delegates con texto y botón (ej. `NetworkPopup`): delimitar la `Column` de texto mediante anclas (`anchors.left: icon.right; anchors.right: button.left`) en lugar de meterlos en un `Row` con `width: parent.width - X` (produce bucle de bindings y el texto se sobrepone al botón). Dar margen lateral (6px) y radio (6px) al delegate para no tapar el contorno del popup.

## Quickshell.Networking (v0.3.x)
- Nombre de la red: **`name`** (NO `ssid`; `.ssid` da undefined).
- `Network`: `name`, `connected`, `known`, `connect()`, `disconnect()`; `WifiNetwork` suma `connectWithPsk(psk)` y señal `connectionFailed(reason)` (`ConnectionFailReason.NoSecrets` = falta contraseña).
- `NetworkDevice`: `name` (interfaz), `type`, `networks`, `disconnect()`.
- **`WifiDevice.scannerEnabled` debe ser `true`** para que liste redes disponibles (si no, solo aparece la conectada). `nmcli dev wifi rescan` NO alimenta el modelo de Quickshell. Activarlo al abrir el popup y apagarlo al cerrarlo.
- `Networking.devices` es `ObjectModel`: usar `.values` para listas y `forEach`. Un array JS usado como `model` no es reactivo: refrescarlo con un `Timer` que reasigne la lista mientras el popup esté visible.
- Al desconectar una red conocida, NetworkManager reconecta solo (autoconnect). Plan: `nmcli connection modify "<nombre>" connection.autoconnect no; nmcli device disconnect <iface>`.

## SocketServer e IPC de Agentes (Quickshell.Io v0.3.x)
- Para sockets UNIX locales, usar `SocketServer` con `handler: Component { Socket { parser: SplitParser { splitMarker: "\n"; onRead: (line) => ... } } }`. Quickshell limpia sockets huérfanos automáticamente al iniciar.
- Los singletons (`pragma Singleton`) son instanciados de forma perezosa por Qt. Para forzar su inicialización al arrancar y abrir sockets de fondo, referenciarlos explícitamente en el `Scope` raíz de `shell.qml` (`readonly property var _bridge: AgentBridge`).

## Auto-cierre y Foco en Layer-Shell (Quickshell.Hyprland)
- Para que una isla o popup layer-shell se cierre/comprima automáticamente al hacer clic fuera ("click-away"), usar `HyprlandFocusGrab`:
  ```qml
  HyprlandFocusGrab {
      active: islandWindow.dashboardVisible
      windows: [islandWindow]
      onCleared: islandWindow.dashboardVisible = false
  }
  ```
  Complementar con `Connections { target: Hyprland; function onActiveToplevelChanged() { ... } }` y `WlrLayershell.keyboardFocus: dashboardVisible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None` para capturar `Keys.onEscapePressed`.
- Bucle de bindings en hover: NUNCA colocar `onEntered`/`onExited` que activan un estado expandido dentro de un Item que se oculta al expandir (ej. dentro de `compactView`). El `MouseArea` debe vivir en el contenedor padre persistente (`shell`) para evitar loops recursivos de render.

## Otros módulos
- Audio: `wpctl get-volume @DEFAULT_AUDIO_SINK@` / `@DEFAULT_AUDIO_SOURCE@`, `wpctl set-volume`, `wpctl set-mute ... toggle`.
- Batería: `Quickshell.Services.UPower` (`UPower.displayDevice`, `percentage` 0-1, `state`, `timeToFull/timeToEmpty`).
- Workspaces: `Quickshell.Hyprland` (`Hyprland.workspaces.values`, `focusedWorkspace`, `Hyprland.dispatch(...)`).
- Quickshell.Wayland (a futuro): `WlSessionLock` (lockscreen nativo), `ScreencopyView` + `Toplevel` (overview de ventanas), `WlrLayershell`.

## Glifos de POM2Icons
Confirmados: `\ue9e7` wifi, `\ue9e8` sin wifi, `\ue9bf` mute, `\ue9c0` volumen, `\ue919`-`\ue91e` batería, `\ue967`/`\ue91f`/`\ue920` notificaciones.
SIN VERIFICAR (adivinados): `\ue97e` refresh, `\ue9c1` micrófono, `\ue9bd` candado, `\ue9d3` engranaje.

## Trampas de Layout y Modelos (Noviembre 2026)
- **Colisión de identificadores reservados en modelos de Repeater**: En un `Repeater` con un array de objetos JavaScript (`[{ id: "dash", ... }]`), `id` es una palabra reservada de QML. Al leer `modelData.id`, el motor QML colisiona o evalúa a `undefined`, dejando propiedades vinculadas (`activeTab`) sin valor. Usar nombres unívocos como `key` o `name` (`{ key: "dash", ... }` y `modelData.key`).
- **Bucles circulares en Positioners (`Column` / `Row`)**: En un `Column` o `Row`, dimensionar un hijo como `height: parent.height - 26` o `width: parent.width - ...` causa un ciclo de dependencia circular; QtQuick detecta el bucle y asigna altura/ancho 0 al elemento. Usar anclajes desacoplados (`anchors.top: tabsHeader.bottom; anchors.bottom: parent.bottom`) o referenciar las dimensiones fijas del Item raíz externo.
- **Geometría Layer-Shell vs Barra superior**: Un `PanelWindow` en `WlrLayer.Top` con `margins.top: 0` comparte el espacio `y=0..26` con `Shell.qml`, quedando físicamente cubierto por la barra. Establecer `margins.top: 26` posiciona la isla exactamente adosada debajo del borde inferior de la barra.
- **Condición de carrera con `HyprlandFocusGrab`**: No cerrar popups/islas en `Hyprland.onActiveToplevelChanged`. Al activarse `HyprlandFocusGrab`, Hyprland despacha un cambio de toplevel activo, lo que cierra el dashboard instantáneamente al intentar abrirlo. Dejar el auto-cierre por clic fuera exclusivamente en el callback `HyprlandFocusGrab.onCleared`.
