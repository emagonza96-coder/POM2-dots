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
    "request_id": "test_q_" + str(int(time.time())),
    "session_id": "test_sess",
    "agent_id": "antigravity",
    "project_name": "POM-2 Island",
    "event_type": "AskUserQuestion",
    "blocking": True,
    "payload": {
        "questions": [
            {
                "question": "¿Qué módulo interactivo prefieres probar ahora?",
                "options": [
                    "Developer Hub (Git & Media)",
                    "Live Code Inspector (IDE View)",
                    "Diff Preview Sintético",
                    "Simulación de Permiso Bash"
                ]
            }
        ]
    }
}

s.sendall((json.dumps(msg) + "\n").encode("utf-8"))
print("[+] Cuestionario enviado a la Isla (EXPANDED_QUESTION).")
print("[...] Esperando que elijas una opción (1-4 y Enter) en el notch...")
resp = b""
while b"\n" not in resp:
    chunk = s.recv(1024)
    if not chunk:
        break
    resp += chunk
s.close()
print(f"[✓] ¡Respuesta recibida de la Isla con éxito!: {resp.decode('utf-8').strip()}")

