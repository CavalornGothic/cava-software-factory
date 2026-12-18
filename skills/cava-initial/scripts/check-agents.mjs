#!/usr/bin/env node
// check-agents: pilnuje plików dla agentów (AGENTS.md, CLAUDE.md, lessons).
// Uruchomienie z katalogu głównego repo:  node .ai/scripts/check-agents.mjs
// Kod wyjścia: 0 = OK (mogą być ostrzeżenia), 1 = błędy.
import fs from "node:fs";
import path from "node:path";

// --- Konfiguracja -----------------------------------------------------------
const ROOT_WARN_BYTES = 10 * 1024;   // główny AGENTS.md: ostrzeżenie
const ROOT_FAIL_BYTES = 24 * 1024;   // główny AGENTS.md: błąd (Codex ucina powyżej 32 KiB)
const NESTED_WARN_BYTES = 6 * 1024;  // zagnieżdżony AGENTS.md: ostrzeżenie
const NESTED_FAIL_BYTES = 12 * 1024; // zagnieżdżony AGENTS.md: błąd
const INBOX_WARN_ENTRIES = 30;       // lessons/inbox.md: czas na porządki
const EXCLUDE_DIRS = new Set([".git", "node_modules", "bin", "obj", "dist", "build", ".next",
  "vendor", ".venv", "venv", "target", "__pycache__"]);
// ----------------------------------------------------------------------------

const ROOT = process.cwd();
const fails = [], warns = [];
const rel = (p) => path.relative(ROOT, p).split(path.sep).join("/");
const read = (p) => fs.readFileSync(p, "utf8");
const isFile = (p) => fs.existsSync(p) && fs.statSync(p).isFile();

function find(name, dir = ROOT, out = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { if (!EXCLUDE_DIRS.has(e.name)) find(name, p, out); }
    else if (e.name === name) out.push(p);
  }
  return out;
}

function candidates(text) {
  const raw = [...text.matchAll(/`([^`\n]+)`/g), ...text.matchAll(/\]\(([^)\s]+)\)/g)].map((m) => m[1]);
  const out = [];
  for (let t of raw) {
    t = t.trim();
    if (!t || /\s/.test(t) || t.includes("://") || /^(mailto:|#|@|-)/.test(t)) continue;
    if (/[*?{}<>$|]/.test(t) || t.includes("YYYY")) continue;
    t = t.split("#")[0].replace(/:\d+(-\d+)?$/, "");
    if (t.startsWith("./")) t = t.slice(2);
    if (!t || !(t.includes("/") || t.endsWith(".md"))) continue;
    out.push(t);
  }
  return out;
}

const exists = (p, base) => p.startsWith("/")
  ? fs.existsSync(path.join(ROOT, p.replace(/^\/+/, "")))
  : fs.existsSync(path.join(base, p)) || fs.existsSync(path.join(ROOT, p));

// 1. AGENTS.md: istnienie i rozmiar
const rootAgents = path.join(ROOT, "AGENTS.md");
const agentsFiles = find("AGENTS.md");
if (!isFile(rootAgents)) fails.push("Brak głównego AGENTS.md w katalogu repo.");
for (const p of agentsFiles) {
  const size = fs.statSync(p).size;
  const isRoot = path.resolve(p) === path.resolve(rootAgents);
  const [warnL, failL] = isRoot ? [ROOT_WARN_BYTES, ROOT_FAIL_BYTES] : [NESTED_WARN_BYTES, NESTED_FAIL_BYTES];
  const kb = `${(size / 1024).toFixed(1)} KB`;
  if (size > failL) fails.push(`${rel(p)}: ${kb} — powyżej limitu ${failL / 1024} KB. Przenieś treść do plików modułów, ADR lub lessons.`);
  else if (size > warnL) warns.push(`${rel(p)}: ${kb} — powyżej progu ostrzeżenia ${warnL / 1024} KB.`);
}

// 2. Ścieżki wskazane w AGENTS.md muszą istnieć
for (const p of agentsFiles) {
  const base = path.dirname(p);
  for (const c of candidates(read(p))) {
    if (!exists(c, base)) fails.push(`${rel(p)}: wskazana ścieżka nie istnieje: ${c}`);
  }
}

// 3. CLAUDE.md zawiera wyłącznie @AGENTS.md
const claudeFiles = find("CLAUDE.md");
if (!isFile(path.join(ROOT, "CLAUDE.md")) && !isFile(path.join(ROOT, ".claude", "CLAUDE.md")))
  warns.push("Brak CLAUDE.md w katalogu repo (Claude Code może nie wczytać AGENTS.md).");
for (const p of claudeFiles) {
  const lines = read(p).split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
  if (!(lines.length === 1 && lines[0] === "@AGENTS.md"))
    fails.push(`${rel(p)}: powinien zawierać wyłącznie linię '@AGENTS.md'.`);
}

// 4. Lessons: indeks i inbox
const lessonsDir = path.join(ROOT, ".ai", "lessons");
const index = path.join(lessonsDir, "README.md");
if (fs.existsSync(lessonsDir)) {
  if (!isFile(index)) warns.push(".ai/lessons/README.md: brak indeksu lessons.");
  else {
    const idx = read(index);
    for (const m of idx.matchAll(/\]\(([^)\s#]+)/g)) {
      if (!m[1].includes("://") && !fs.existsSync(path.join(lessonsDir, m[1])))
        fails.push(`.ai/lessons/README.md: link do nieistniejącego pliku: ${m[1]}`);
    }
    for (const f of fs.readdirSync(lessonsDir).sort()) {
      if (f.endsWith(".md") && f !== "README.md" && f !== "inbox.md" && !idx.includes(`(${f})`))
        warns.push(`.ai/lessons/${f}: plik nie jest wpisany do indeksu README.md.`);
    }
  }
  const inbox = path.join(lessonsDir, "inbox.md");
  if (isFile(inbox)) {
    const n = (read(inbox).match(/^### /gm) || []).length;
    if (n > INBOX_WARN_ENTRIES)
      warns.push(`.ai/lessons/inbox.md: ${n} wpisów — czas przenieść powtarzające się do lessons i usunąć resztę.`);
  }
}

// --- Wynik ------------------------------------------------------------------
for (const w of warns) console.log(`WARN  ${w}`);
for (const f of fails) console.log(`FAIL  ${f}`);
console.log(`\ncheck-agents: ${agentsFiles.length} plików AGENTS.md, ${claudeFiles.length} CLAUDE.md, ` +
  `${warns.length} ostrzeżeń, ${fails.length} błędów.`);
process.exit(fails.length ? 1 : 0);
