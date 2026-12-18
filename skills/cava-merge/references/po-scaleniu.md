# Kroki po scaleniu

Zmienne: `PR`, `NR` (issue z `Closes #<nr>` w opisie PR albo z gałęzi `*issue-<nr>-*`; dla epika numer z `epic/<nr>-<slug>`), `BASE`, `MERGE_SHA`, `MAIN` — główny katalog repozytorium (`dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`).

## A. Status specyfikacji (tylko scalenie do gałęzi bazowej)

1. Specyfikacja: linia `Spec:` (także `Specyfikacja:` / `Specification:`) w pierwszych 10 niepustych liniach treści issue (dla epika — treści epika albo pierwszego sub-issue). Brak → pomiń krok A.
2. Ile issue realizuje specyfikację: pole „Powiązania” w specyfikacji i `gh issue list --state all --search "\"<ścieżka>\" in:body" --json number,state,body`.
   - **PR epika** albo jedyne issue specyfikacji, albo wszystkie pozostałe issue specyfikacji zamknięte → status `Wdrożona`;
   - inne issue tej specyfikacji (linia `Faza:`) jeszcze otwarte → status zostaje `W implementacji`, w historii zmian tylko wpis o scalonej fazie.
3. Zmiana w głównym katalogu repo (nie w worktree; gałąź issue nie przyjmuje już commitów):

   ```bash
   git -C "$MAIN" status --porcelain -- docs/specs   # zmiany w specyfikacjach → nie ruszaj, ostrzeżenie
   git -C "$MAIN" switch "$BASE"
   git -C "$MAIN" pull --ff-only
   ```

   Edytuj tylko: status w metadanych specyfikacji, status w wierszu indeksu `docs/specs/<moduł>/README.md`, wiersz w historii zmian specyfikacji:
   `YYYY-MM-DD | Wdrożona: #<NR> (PR #<PR>) scalone do <BASE> (<krótki MERGE_SHA>)` albo `… | Faza <n> scalona: #<NR> (PR #<PR>) …`.

   ```bash
   git -C "$MAIN" add -- <specyfikacja> <indeks modułu>
   git -C "$MAIN" commit -m "docs(specs): mark <slug> as deployed (#<NR>)"     # albo: record phase <n> of <slug> (#<NR>)
   git -C "$MAIN" push origin "$BASE"
   ```

   Hook `cava-guard` poprosi o potwierdzenie pushu na gałąź bazową — to oczekiwane. Gałąź chroniona albo odmowa → gałąź `docs/spec-status-<slug>` i PR (bez etykiet), informacja w raporcie.
   Główny katalog był na innej gałęzi z niezacommitowanymi zmianami → nie przełączaj; ostrzeżenie „status do ustawienia ręcznie”.

## B. Issue

```bash
gh issue view <NR> --json state,stateReason
```

- PR do bazowej: issue nadal otwarte → `gh issue close <NR> --comment "🤖 cava-merge: scalone w PR #<PR>"`.
- PR epika: zamknij epik i każde otwarte sub-issue (`gh api "repos/{owner}/{repo}/issues/<NR>/sub_issues" --jq '.[] | select(.state=="open") | .number'`) tym samym komentarzem.
- PR sub-issue do `epic/*`: nic (issue zamknie scalenie epika do bazowej).

## C. Kanban

```bash
bash "<katalog skilla>/scripts/set-project-status.sh" <NR> "QA" "Testy" "Do testów" "Testing"
```

`<NR>` = issue (PR do bazowej) albo epik (PR epika). Nazwy kolumn z `AGENTS.md` / `.ai/agentic.config.json` → `project.statuses.qa`, gdy są. Kody: 0 przesunięto, 3 brak projektu/kolumny (informacja), 1 błąd API (ostrzeżenie, podpowiedź `gh auth refresh -s project`). PR sub-issue do `epic/*` — bez zmian.

## D. Sprzątanie

Procedura `cava-cleanup <PR>` (tryb jednego PR): `app-down` w worktree, `git worktree remove` bez `--force`, usunięcie gałęzi lokalnej (`-D`, bo squash) i zdalnej — tylko gdy drzewo czyste i wszystko wypchnięte. Wynik (usunięte / zostawione z powodem) do raportu i komentarza.
