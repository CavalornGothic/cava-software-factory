#!/usr/bin/env python3
"""check-agents: pilnuje plików dla agentów (AGENTS.md, CLAUDE.md, lessons).

Uruchomienie z katalogu głównego repo:  python .ai/scripts/check-agents.py
Kod wyjścia: 0 = OK (mogą być ostrzeżenia), 1 = błędy.
"""
import os
import re
import sys

# --- Konfiguracja -----------------------------------------------------------
ROOT_WARN_BYTES = 10 * 1024    # główny AGENTS.md: ostrzeżenie
ROOT_FAIL_BYTES = 24 * 1024    # główny AGENTS.md: błąd (Codex ucina powyżej 32 KiB)
NESTED_WARN_BYTES = 6 * 1024   # zagnieżdżony AGENTS.md: ostrzeżenie
NESTED_FAIL_BYTES = 12 * 1024  # zagnieżdżony AGENTS.md: błąd
INBOX_WARN_ENTRIES = 30        # lessons/inbox.md: czas na porządki
EXCLUDE_DIRS = {".git", "node_modules", "bin", "obj", "dist", "build", ".next",
                "vendor", ".venv", "venv", "target", "__pycache__"}
# ----------------------------------------------------------------------------

ROOT = os.getcwd()
fails, warns = [], []


def rel(p):
    return os.path.relpath(p, ROOT).replace(os.sep, "/")


def find(name):
    out = []
    for d, dirs, files in os.walk(ROOT):
        dirs[:] = [x for x in dirs if x not in EXCLUDE_DIRS]
        if name in files:
            out.append(os.path.join(d, name))
    return sorted(out)


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def candidates(text):
    raw = re.findall(r"`([^`\n]+)`", text) + re.findall(r"\]\(([^)\s]+)\)", text)
    out = []
    for t in raw:
        t = t.strip()
        if not t or re.search(r"\s", t) or "://" in t or t.startswith(("mailto:", "#", "@", "-")):
            continue
        if re.search(r"[*?{}<>$|]", t) or "YYYY" in t:
            continue
        t = t.split("#")[0]
        t = re.sub(r":\d+(-\d+)?$", "", t)
        if t.startswith("./"):
            t = t[2:]
        if not t or not ("/" in t or t.endswith(".md")):
            continue
        out.append(t)
    return out


def exists(path, base):
    if path.startswith("/"):
        return os.path.exists(os.path.join(ROOT, path.lstrip("/")))
    return os.path.exists(os.path.join(base, path)) or os.path.exists(os.path.join(ROOT, path))


# 1. AGENTS.md: istnienie i rozmiar
root_agents = os.path.join(ROOT, "AGENTS.md")
agents_files = find("AGENTS.md")
if not os.path.isfile(root_agents):
    fails.append("Brak głównego AGENTS.md w katalogu repo.")
for p in agents_files:
    size = os.path.getsize(p)
    is_root = os.path.abspath(p) == os.path.abspath(root_agents)
    warn_l, fail_l = (ROOT_WARN_BYTES, ROOT_FAIL_BYTES) if is_root else (NESTED_WARN_BYTES, NESTED_FAIL_BYTES)
    kb = f"{size / 1024:.1f} KB"
    if size > fail_l:
        fails.append(f"{rel(p)}: {kb} — powyżej limitu {fail_l // 1024} KB. Przenieś treść do plików modułów, ADR lub lessons.")
    elif size > warn_l:
        warns.append(f"{rel(p)}: {kb} — powyżej progu ostrzeżenia {warn_l // 1024} KB.")

# 2. Ścieżki wskazane w AGENTS.md muszą istnieć
for p in agents_files:
    base = os.path.dirname(p)
    for c in candidates(read(p)):
        if not exists(c, base):
            fails.append(f"{rel(p)}: wskazana ścieżka nie istnieje: {c}")

# 3. CLAUDE.md zawiera wyłącznie @AGENTS.md
claude_files = find("CLAUDE.md")
if not os.path.isfile(os.path.join(ROOT, "CLAUDE.md")) and not os.path.isfile(os.path.join(ROOT, ".claude", "CLAUDE.md")):
    warns.append("Brak CLAUDE.md w katalogu repo (Claude Code może nie wczytać AGENTS.md).")
for p in claude_files:
    lines = [l.strip() for l in read(p).splitlines() if l.strip()]
    if lines != ["@AGENTS.md"]:
        fails.append(f"{rel(p)}: powinien zawierać wyłącznie linię '@AGENTS.md'.")

# 4. Lessons: indeks i inbox
lessons_dir = os.path.join(ROOT, ".ai", "lessons")
index = os.path.join(lessons_dir, "README.md")
if os.path.isdir(lessons_dir):
    if not os.path.isfile(index):
        warns.append(".ai/lessons/README.md: brak indeksu lessons.")
    else:
        idx = read(index)
        for link in re.findall(r"\]\(([^)\s#]+)", idx):
            if "://" not in link and not os.path.exists(os.path.join(lessons_dir, link)):
                fails.append(f".ai/lessons/README.md: link do nieistniejącego pliku: {link}")
        for f in sorted(os.listdir(lessons_dir)):
            if f.endswith(".md") and f not in ("README.md", "inbox.md") and f"({f})" not in idx:
                warns.append(f".ai/lessons/{f}: plik nie jest wpisany do indeksu README.md.")
    inbox = os.path.join(lessons_dir, "inbox.md")
    if os.path.isfile(inbox):
        n = len(re.findall(r"^### ", read(inbox), flags=re.M))
        if n > INBOX_WARN_ENTRIES:
            warns.append(f".ai/lessons/inbox.md: {n} wpisów — czas przenieść powtarzające się do lessons i usunąć resztę.")

# --- Wynik ------------------------------------------------------------------
for w in warns:
    print(f"WARN  {w}")
for f in fails:
    print(f"FAIL  {f}")
print(f"\ncheck-agents: {len(agents_files)} plików AGENTS.md, {len(claude_files)} CLAUDE.md, "
      f"{len(warns)} ostrzeżeń, {len(fails)} błędów.")
sys.exit(1 if fails else 0)
