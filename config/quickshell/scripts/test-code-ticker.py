#!/usr/bin/env python3
import socket
import json
import os
import time

sock_path = "/tmp/pom2.sock"
if not os.path.exists(sock_path):
    runtime = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    sock_path = os.path.join(runtime, "pom2.sock")

if not os.path.exists(sock_path):
    print(f"[-] Socket no encontrado en {sock_path}. ¿Está Quickshell corriendo?")
    exit(1)

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(sock_path)

msg = {
    "request_id": "test_ticker_" + str(int(time.time())),
    "session_id": "test_sess",
    "agent_id": "claude",
    "project_name": "modpack-core",
    "event_type": "PreToolUse",
    "blocking": False,
    "payload": {
        "tool_name": "Edit",
        "file_path": "src/kubejs/recipes.js",
        "command": "Edit recipes.js",
        "lang": "JS",
        "line_start": 12,
        "old_string": "const RATIO = 0.196",
        "new_string": "const RATIO = 0.25 // Buffed recipe ratio",
        "lines": [
            "export function registerRecipes(e) {",
            "  const items = e.getItems();"
        ],
        "bash_output": {
            "command": "./gradlew test",
            "lastLine": "RecipeTest > testRatio() PASSED (14ms)",
            "isPassed": True,
            "isFailed": False
        }
    }
}

s.sendall((json.dumps(msg) + "\n").encode("utf-8"))
s.close()
print("[+] Evento de Código enviado (COMPACT_CODE_TICKER). Clic o Espacio para EXPANDED_IDE_VIEW.")

