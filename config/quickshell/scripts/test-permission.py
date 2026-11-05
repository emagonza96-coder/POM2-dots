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
    "request_id": "test_perm_" + str(int(time.time())),
    "session_id": "test_sess",
    "agent_id": "antigravity",
    "project_name": "POM-2 Island",
    "event_type": "PermissionRequest",
    "blocking": True,
    "payload": {
        "tool_name": "Bash",
        "command": "git push --force origin main",
        "file_path": "src/main.rs",
        "diff": "--- src/main.rs\n+++ src/main.rs\n@@ -10,3 +10,4 @@\n- const RATIO = 0.196;\n+ const RATIO = 0.25; // Updated\n",
        "diff_additions": 1,
        "diff_deletions": 1
    }
}

s.sendall((json.dumps(msg) + "\n").encode("utf-8"))
print("[+] Permiso de prueba enviado a la Isla (EXPANDED_PERMISSION).")
print("[...] Esperando tu confirmación interactiva en el notch (pulsa Allow o Deny)...")
resp = b""
while b"\n" not in resp:
    chunk = s.recv(1024)
    if not chunk:
        break
    resp += chunk
s.close()
print(f"[✓] ¡Confirmación recibida de la Isla con éxito!: {resp.decode('utf-8').strip()}")

