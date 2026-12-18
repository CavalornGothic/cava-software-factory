# Worktree issue i plik metadanych `.ai/worktree.json`

## Zasada

Każde issue ma **własny worktree** w stałym miejscu obok głównego repozytorium:

```
<katalog nadrzędny>/
├── moj-projekt/                         ← główne repozytorium (tu nic nie implementujemy)
└── .cava-worktrees/
    └── moj-projekt/
        ├── issue-41/                   ← worktree issue #41
        │   └── .ai/worktree.json       ← metadane (nie w gicie)
        └── issue-57/
```

Ścieżkę liczysz od głównego repozytorium (`git rev-parse --path-format=absolute --git-common-dir` → jego katalog nadrzędny), więc jest taka sama niezależnie od tego, skąd wywołano skill. Dzięki temu skill sprzątający wie, gdzie szukać: `<nadrzędny>/.cava-worktrees/*/issue-*/.ai/worktree.json`.

Wymaga gita 2.31+ (`--path-format=absolute`); starszy git → `BLOCKED` z prośbą o aktualizację.

Skill `cava-issue` usuwa worktree oraz lokalną i zdalną gałąź issue **tylko** po scaleniu PR przez człowieka do gałęzi bazowej repozytorium (sekcja „Po scaleniu przez człowieka”, krok D w `SKILL.md`), według warunków z sekcji „Kontrakt dla skilla sprzątającego”. W trybie epica, przy `BLOCKED`, `NOT_READY` i `--plan-only` niczego nie usuwa — to zostaje dla skilla sprzątającego albo człowieka.

## Plik `.ai/worktree.json`

Lokalny plik tej maszyny, opisujący worktree. Nie jest wersjonowany: wpis `/.ai/worktree.json` trafia do `info/exclude` we wspólnym katalogu gita (dotyczy wszystkich worktree tego repo), a nie do `.gitignore`. Zapisuj jako poprawny JSON w UTF-8 bez BOM; ścieżki bezwzględne z ukośnikami `/` (także na Windows, np. `C:/repos/...`), czasy w ISO 8601 z offsetem.

### Schemat

```json
{
  "schema": "cava-worktree/1",
  "createdBy": "cava-issue",
  "repo": "owner/moj-projekt",
  "issue": 57,
  "issueTitle": "Limity wagowe naczepy w planie załadunku",
  "issueUrl": "https://github.com/owner/moj-projekt/issues/57",
  "mainRepoPath": "C:/repos/moj-projekt",
  "worktreePath": "C:/repos/.cava-worktrees/moj-projekt/issue-57",
  "branch": "feat/issue-57-limity-wagowe-naczepy",
  "target": "main",
  "mode": "single",
  "epic": null,
  "spec": "docs/specs/plan-zaladunku/2026-11-18-limity-wagowe-naczepy.md",
  "runLog": ".ai/runs/2026-11-18-issue-57-limity-wagowe-naczepy.md",
  "pr": { "number": 63, "url": "https://github.com/owner/moj-projekt/pull/63" },
  "prState": "DRAFT",
  "status": "in-progress",
  "result": null,
  "createdAt": "2026-11-18T09:14:02+01:00",
  "updatedAt": "2026-11-18T11:40:27+01:00"
}
```

| Pole | Wartości / opis |
|---|---|
| `schema` | zawsze `cava-worktree/1` — skill sprzątający rozpoznaje po nim format |
| `mode` | `single` albo `epic` (wtedy `epic` = numer epica, `target` = gałąź `epic/…`) |
| `spec` | ścieżka specyfikacji z issue albo `null` |
| `pr` | `null` do czasu utworzenia draftu |
| `prState` | `null`, `DRAFT`, `OPEN`, `MERGED`, `CLOSED` — stan z ostatniej aktualizacji (skill sprzątający i tak sprawdza aktualny przez `gh`) |
| `status` | `in-progress`, `plan-ready`, `not-ready`, `blocked`, `done` |
| `result` | `null` w trakcie; na końcu status wyniku skilla: `DONE`, `PLAN_READY`, `NOT_READY`, `BLOCKED` |

### Kiedy aktualizować

| Moment | Zmiana |
|---|---|
| Etap 1, zaraz po `git worktree add` (lub przy wznowieniu, gdy pliku brak) | utworzenie: wszystkie pola, `status: in-progress`, `pr: null` |
| Etap 2, po utworzeniu draft PR | `pr`, `prState: DRAFT` |
| `--plan-only` | `status: plan-ready`, `result: PLAN_READY` |
| `NOT_READY` / `BLOCKED` w dowolnym etapie | `status`, `result` |
| Etap 6, PR Ready | `prState: OPEN` |
| Wywołanie po scaleniu PR przez człowieka (bazowa albo `epic/*`) | `prState: MERGED` |
| Koniec pracy | `status: done`, `result: DONE` |

Każda zmiana aktualizuje `updatedAt`. Przy wznowieniu: wczytaj plik, sprawdź, że `issue` się zgadza, i kontynuuj.

## Kontrakt dla skilla sprzątającego (te same warunki stosuje `cava-issue` w etapie 6, krok 10)

Skill sprzątający może bezpiecznie usunąć worktree, gdy jednocześnie:

1. `schema` = `cava-worktree/1` i `worktreePath` = faktyczna ścieżka worktree,
2. aktualny stan PR z `gh pr view <pr> --json state` to `MERGED` albo `CLOSED` (lub issue zamknięte, a PR nie powstał),
3. `git -C <worktree> status --porcelain` jest puste,
4. brak niewypchniętych commitów (`git -C <worktree> log @{u}..` puste, a gałąź ma upstream),

i robi to przez `pwsh .ai/scripts/app-down.ps1` w worktree (gdy istnieje — zatrzymuje aplikację QA i usuwa kontenery z etykietą `cava.worktree=<ścieżka>`), następnie `git worktree remove <ścieżka>` + `git worktree prune` — nigdy przez samo kasowanie katalogu. Worktree bez `.ai/worktree.json` (utworzone ręcznie) wymagają decyzji człowieka.
