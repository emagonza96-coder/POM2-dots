#!/usr/bin/env python3
import sys
import os
import json

def extract_summary(transcript_path):
    if not os.path.isfile(transcript_path):
        return {"short_preview": "Sesión finalizada", "full_markdown": ""}

    tail_bytes = 32768
    try:
        size = os.path.getsize(transcript_path)
        with open(transcript_path, "r", encoding="utf-8", errors="ignore") as f:
            if size > tail_bytes:
                f.seek(size - tail_bytes)
                # descartar primera línea potencialmente partida
                f.readline()
            lines = f.readlines()

        for line in reversed(lines):
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
            except Exception:
                continue

            # Compatible con Claude Code / Antigravity / Gemini transcripts
            role = entry.get("role") or entry.get("source") or entry.get("message", {}).get("role")
            if role in ("assistant", "MODEL"):
                text = ""
                msg = entry.get("message", entry)
                content = msg.get("content") or msg.get("text") or ""
                if isinstance(content, list):
                    for part in content:
                        if isinstance(part, dict) and part.get("type") in ("text", "output"):
                            text += part.get("text", "") + "\n"
                        elif isinstance(part, str):
                            text += part + "\n"
                elif isinstance(content, str):
                    text = content

                text = text.strip()
                if text:
                    # Limpiar bloques de código pesados
                    lines_text = [l for l in text.split("\n") if l.strip()]
                    clean_lines = []
                    for l in lines_text:
                        if l.strip().startswith("```"):
                            clean_lines.append("[code block]")
                        else:
                            clean_lines.append(l.strip())
                    short = " · ".join(clean_lines[:2])
                    if len(short) > 140:
                        short = short[:137] + "..."
                    return {
                        "short_preview": short,
                        "full_markdown": text
                    }
    except Exception as e:
        return {"short_preview": f"Error leyendo transcript: {e}", "full_markdown": ""}

    return {"short_preview": "Tarea completada sin resumen.", "full_markdown": ""}

def main():
    if len(sys.argv) < 2:
        print(json.dumps({"short_preview": "Sesión completada", "full_markdown": ""}))
        return
    path = os.path.expanduser(sys.argv[1])
    res = extract_summary(path)
    print(json.dumps(res))

if __name__ == "__main__":
    main()

