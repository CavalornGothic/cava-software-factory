---
name: cava-flow
description: "Automatyzacja procesu cava-*: skrypt cava-next (bez LLM, tylko odczyt GitHuba i repo) ustala następny krok — skill, rolę (autor albo recenzent, czyli inny model) i argumenty — albo STOP dla człowieka; runner cava-flow.ps1 w pętli uruchamia kroki w świeżych procesach harnessów (claude -p, codex exec; role w .ai/agentic.config.json), scala PR sub-issue do epic/* po zielonym cava-gate i APPROVE innego modelu, kończy na STOP, BLOCKED albo po limicie rund przeglądu z podsumowaniem w PR. Hook cava-guard (PreToolUse) blokuje modelowi --force, --admin, git add -A i wymaga potwierdzenia człowieka dla gh pr merge i push na gałąź bazową. W sesji interaktywnej: pokazuje następny krok i proponuje jego wykonanie. Tryb --setup: hook w .claude/settings.json i sekcja flow. Użyj po /cava-flow CEL, „co dalej z issue #NR”, „następny krok”, „puść proces”, „uruchom runner”, „/cava-flow --setup”."
license: MIT
---

# cava-flow — następny krok, runner i hook ochronny

Trzy elementy (szczegóły ustawień: `references/konfiguracja.md`):

| Element | Plik | Co robi |
|---|---|---|
| `cava-next` | `scripts/cava-next.ps1` | Czyta stan (status specyfikacji, plik przeglądu specyfikacji, issue, sub-issues, PR, status `cava-gate`, komentarze `🤖 cava-review` i `🤖 cava-issue`) i zwraca JSON z następnym krokiem. Niczego nie zmienia. |
| runner | `scripts/cava-flow.ps1` | Pętla: `cava-next` → krok w świeżym procesie harnessu roli → znowu `cava-next`. Scala do `epic/*` sam (skrypt, nie model). Stan żyje w GitHubie i repo — przerwany runner wznawia ta sama komenda. |
| hook | `scripts/cava-guard.ps1` | `PreToolUse` dla Bash/PowerShell w Claude Code: `deny` dla `push --force`/`-f`/`+refspec`, `--admin`, `git add -A`/`--all`/`.`; `ask` dla `gh pr merge` i push na gałąź bazową (w runnerze: `deny`). |

Ścieżka skryptów w projekcie: katalog tego skilla, np. `.claude/skills/cava-flow/scripts/` (Claude Code) albo `.agents/skills/cava-flow/scripts/` (Codex i inne). Wymagają PowerShell 7 i `gh`.

## Wywołanie

- `/cava-flow <cel>` — sesja interaktywna: pokaż następny krok i zaproponuj go (sekcja „Tryb interaktywny”). `<cel>`: ścieżka specyfikacji, numer issue, epika lub PR (numer PR rozpoznawany sam), `pr:<nr>`.
- `/cava-flow --run <cel>` — uruchom runner w terminalu (sekcja „Runner”).
- `/cava-flow --setup` — przygotuj projekt (sekcja „Setup”).

## Maszyna stanów (skrót)

| Stan | Krok | Rola |
|---|---|---|
| Specyfikacja `Szkic` | STOP — dokończ specyfikację | człowiek |
| `Do review`, brak przeglądu bieżącej wersji (albo po odpowiedzi autora) | `cava-spec-review <ścieżka>` | recenzent |
| `Do review`, ostatnia runda `CHANGES` dla bieżącej wersji | `cava-spec-writer --fix <ścieżka>` | autor |
| `Do review`, `APPROVE` dla bieżącej wersji | STOP — człowiek ustawia `Zatwierdzona` | człowiek |
| `Zatwierdzona` bez issue | STOP — `cava-issue-push` (akceptacja planu przez człowieka) | człowiek |
| Issue bez PR, PR Draft, bramka nie `success` | `cava-issue <nr>` | autor |
| PR z konfliktem | `cava-resolve-conflicts <pr>` | autor |
| PR Ready, brak przeglądu dla head | `cava-review <pr>` | recenzent |
| Przegląd `CHANGES` dla head | `cava-issue <nr>` (poprawki) | autor |
| `CHANGES` × limit (domyślnie 3) | STOP | człowiek |
| `APPROVE` dla head, baza `epic/*`, model recenzenta ≠ autora | `MERGE_EPIC` | runner |
| `APPROVE` dla head, baza = gałąź bazowa | STOP — `/cava-merge <pr>` | człowiek |
| Ostatni wpis dziennika `Blokada` dla head | STOP | człowiek |
| Epik | pierwsze niescalone sub-issue; wszystkie scalone → `cava-issue <epik> --epic` (PR epika) | autor |

## Tryb interaktywny

1. Uruchom `pwsh <katalog skilla>/scripts/cava-next.ps1 <cel>` (dla PR: `-Pr <nr>`) w katalogu głównym repo. Wynik to jedna linia JSON.
2. Pokaż: akcję, skill i argumenty, rolę, powód, kontekst (issue, epik, PR, krótki sha).
3. Zależnie od akcji:
   - `RUN` z rolą `author` — zaproponuj wykonanie w tej sesji (wywołanie skilla `<skill> <args>`); wykonaj dopiero po zgodzie użytkownika;
   - `RUN` z rolą `reviewer` — przegląd musi zrobić **inny model** niż autor. Jeśli ta sesja jest modelem autora (sprawdź model w nagłówkach `🤖 cava-issue` w PR albo w pliku przeglądu specyfikacji), nie wykonuj — podaj polecenie dla drugiego harnessu (np. `codex exec '$cava-review 63'`);
   - `MERGE_EPIC` — podaj polecenie runnera; sam nie scalaj (model nie wywołuje `gh pr merge`);
   - `STOP` — wyjaśnij, czego potrzeba od człowieka (np. `/cava-merge 63`, zatwierdzenie specyfikacji), bez dalszych kroków;
   - `DONE` / `ERROR` — raport.
4. Po wykonanym kroku możesz zapytać `cava-next` ponownie i zaproponować kolejny.

## Runner

```powershell
pwsh .claude/skills/cava-flow/scripts/cava-flow.ps1 <cel> [-DryRun] [-MaxSteps 30]
```

Uruchamia człowiek w terminalu (albo skill na wyraźną prośbę — wtedy w tle, z raportem na końcu). Kody wyjścia: 0 DONE, 3 STOP (decyzja człowieka), 1 błąd. Przy STOP runner dodaje do PR komentarz `🤖 cava-flow · STOP` z powodem. Brak postępu (ten sam krok dwa razy z rzędu bez zmiany stanu) → STOP. Logi kroków: katalog tymczasowy systemu, `cava-flow/<repo>/`.

Każdy krok dostaje zmienne środowiskowe: `CAVA_ROLE` (`author`/`reviewer`), `CAVA_MODEL` (z `flow.roles.<rola>.model`, gdy ustawione) i `CAVA_FLOW=1`. Skille używają `CAVA_MODEL` w nagłówkach komentarzy, a hook w trybie runnera zamienia `ask` na `deny`.

## Setup

Po akceptacji planu przez użytkownika, na gałęzi `chore/cava-flow` z PR do gałęzi bazowej (domyślnie):

1. **Hook Claude Code** — dopisz do `.claude/settings.json` (scal z istniejącą zawartością, nie nadpisuj innych hooków i uprawnień) wpis z `references/konfiguracja.md`, sekcja „Hook”. Sprawdź działanie: `echo '{"tool_name":"Bash","tool_input":{"command":"git add -A"}}' | pwsh -NoProfile -File .claude/skills/cava-flow/scripts/cava-guard.ps1` → `deny`.
2. **Codex** — reguły z sekcji „Codex” (zabezpieczenie słabsze niż hook; opisz ograniczenia w PR).
3. **Sekcja `flow`** w `.ai/agentic.config.json` — role, modele, komendy harnessów, limity (sekcja „Runner”). Modele autora i recenzenta muszą być różne.
4. **Uprawnienia trybu bez interakcji** — `claude -p` i `codex exec` muszą móc uruchamiać `git`, `gh`, `pwsh` i komendy bramki bez pytania (allowlista w `.claude/settings.json` → `permissions.allow`; Codex: sandbox z dostępem do sieci). Zaproponuj minimalną listę na podstawie `AGENTS.md` i bramki; nie dodawaj `Bash(*)`.
5. `.gitignore` bez zmian — runner nie zapisuje plików w repo.

## Raport

Tryb interaktywny: wynik `cava-next` i co zrobiono. Runner: lista wykonanych kroków, końcowa akcja i powód. Marker:

```text
Next: <action> <skill> <args> · rola: <role> · <reason>
```

## Pliki

- `scripts/cava-next.ps1`, `scripts/cava-flow.ps1`, `scripts/cava-guard.ps1`
- `references/konfiguracja.md` — sekcja `flow`, hook, reguły Codex.
