---
name: cava-cleanup
description: "Bezpieczne sprzątanie worktree i gałęzi po scalonych PR. Dwa tryby: z numerem PR (wywołuje go cava-merge albo runner po scaleniu) sprząta tylko worktree tego PR; bez argumentu przegląda wszystkie worktree w .cava-worktrees/REPO. Rozpoznaje je po .ai/worktree.json (numer issue, gałąź, PR, status) z cava-issue, a gdy go brak — po gałęzi i jej PR. Usuwa worktree (po app-down) oraz lokalną i zdalną gałąź tylko przy scalonym PR, bez --force. Zostawia i tylko raportuje: zmiany niezacommitowane lub niewypchnięte, PR otwarty, PR zamknięty bez scalenia, brak PR. Użyj po /cava-cleanup, /cava-cleanup NR-PR, „posprzątaj worktree”, „usuń stare gałęzie”, „wyczyść po scalonych PR”."
license: MIT
---

# cava-cleanup — sprzątanie worktree i gałęzi

Usuwasz **tylko** to, co na pewno jest już niepotrzebne: worktree i gałęzie PR scalonych. Wszystko inne zostaje i trafia do raportu — decyzję podejmuje człowiek. Nigdy `--force`, nigdy `rm -rf` katalogu worktree.

## Wywołanie

- `<nr-pr>` / `#<nr-pr>` / URL PR — tryb jednego PR (z `cava-merge`, runnera albo ręcznie).
- bez argumentu — przegląd wszystkich worktree repozytorium.
- `--dry-run` — tylko raport, nic nie usuwaj.

Wywołanie upoważnia do: `app-down` w worktree, `git worktree remove` (bez `--force`), `git worktree prune`, usunięcia gałęzi lokalnej (`git branch -D` — squash merge nie oznacza gałęzi jako scalonej) i zdalnej (`git push origin --delete`) **wyłącznie** dla worktree i gałęzi, które spełniają warunki z tabeli. Nic poza tym.

## Krok 1. Lokalizacja

```bash
MAIN=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
REPO=$(gh repo view --json name --jq .name)
WT_ROOT="$(dirname "$MAIN")/.cava-worktrees/$REPO"
BASE=$(gh repo view --json defaultBranchRef --jq .defaultBranchRef.name)
git -C "$MAIN" worktree list --porcelain
```

Polecenia git uruchamiaj z `$MAIN` (`git -C "$MAIN" …`), nigdy z wnętrza usuwanego worktree. Jeśli bieżący katalog jest worktree do usunięcia — najpierw przejdź do `$MAIN`.

## Krok 2. Kandydaci

**Tryb jednego PR:** `gh pr view <pr> --json number,state,headRefName,baseRefName,mergedAt` → gałąź `headRefName`; worktree tej gałęzi z `git worktree list --porcelain` (może go nie być — wtedy tylko gałęzie).

**Tryb przeglądu:** każdy worktree z `git worktree list` poza `$MAIN`, którego ścieżka leży w `$WT_ROOT` (worktree spoza `$WT_ROOT` tylko raportujesz, nie ruszasz). Dla każdego:

1. `.ai/worktree.json` istnieje i `schema = cava-worktree/1`, a `worktreePath` = faktyczna ścieżka → `issue`, `branch`, `pr.number` z pliku;
2. inaczej (worktree spoza issue albo bez metadanych) → gałąź z `git worktree list`, PR: `gh pr list --head <gałąź> --state all --json number,state,mergedAt,baseRefName`.

Dodatkowo w trybie przeglądu: lokalne gałęzie `*issue-*` i `epic/*` bez worktree, których PR jest scalony — kandydaci do usunięcia samej gałęzi.

## Krok 3. Decyzja

Aktualny stan PR zawsze z `gh` (pole `prState` w `.ai/worktree.json` może być nieaktualne).

| Stan | Decyzja |
|---|---|
| PR `MERGED`, drzewo czyste, nic niewypchniętego | **usuń** worktree, gałąź lokalną i zdalną |
| zmiany niezacommitowane (`git -C <wt> status --porcelain` niepuste, pliki ignorowane nie przeszkadzają) | zostaw — raport |
| commity niewypchnięte (`git -C <wt> log --oneline @{u}..` niepuste albo brak upstream przy commitach spoza bazowej) | zostaw — raport |
| PR `OPEN` (także Draft) | zostaw — raport |
| PR `CLOSED` bez scalenia | zostaw — raport (**PR zamknięty bez scalenia**: człowiek decyduje, czy praca jest do porzucenia) |
| brak PR | zostaw — raport |
| gałąź jest gałęzią bazową albo `epic/*` z otwartym PR epika | nie ruszaj |

PR scalony do `epic/*` też jest scalony — worktree sub-issue sprzątasz normalnie.

## Krok 4. Usunięcie

Dla każdego worktree z decyzją „usuń” (przy `--dry-run` tylko wypisz polecenia):

```bash
WT=<ścieżka>; BRANCH=<gałąź>
test -f "$WT/.ai/scripts/app-down.ps1" && (cd "$WT" && pwsh .ai/scripts/app-down.ps1)   # aplikacja QA i kontenery worktree
git -C "$WT" status --porcelain            # sprawdź ponownie tuż przed usunięciem
git -C "$MAIN" worktree remove "$WT"       # bez --force
git -C "$MAIN" worktree prune
git -C "$MAIN" branch -D "$BRANCH"
git -C "$MAIN" push origin --delete "$BRANCH"
```

- `worktree remove` się nie udał (pliki nieśledzone, blokada) → zostaw, raport z komunikatem. Nie usuwaj gałęzi, której worktree został.
- Gałąź zdalna już nie istnieje (GitHub usuwa ją po scaleniu, gdy repo ma tę opcję) → informacja, nie błąd.
- Pusty katalog `$WT_ROOT` po usunięciu ostatniego worktree możesz usunąć (`rmdir`, tylko pusty).

## Raport

Tabela: worktree / gałąź, issue, PR i jego stan, decyzja, powód. Osobno lista „do decyzji człowieka” (zmiany niezacommitowane, niewypchnięte, PR zamknięty bez scalenia, brak PR) z podpowiedzią, co sprawdzić. Marker:

```text
Cleanup: usunięto <n> worktree, <m> gałęzi | zostawiono <k> (do decyzji człowieka)
```
