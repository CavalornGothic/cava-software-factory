# Polecenia GitHub (gh)

Wszystkie wywołania z katalogu repozytorium. `OWNER`, `REPO`, `BASE` z kroku 1.

## Utworzenie issue

```bash
BODY=$(mktemp)
# … zapisz treść …
URL=$(gh issue create --title "<tytuł>" --body-file "$BODY")
NR=${URL##*/}
```

Nigdy nie dodawaj `--label`, `--assignee`, `--milestone`, `--project` (projekt obsługuje krok niżej, żeby kontrolować kolumnę).

Aktualizacja treści (np. lista faz w epiku): `gh issue edit <nr> --body-file "$BODY"`.

## Sub-issues (podpięcie do epica)

REST wymaga wewnętrznego `id` issue (liczba z API), **nie** numeru:

```bash
CHILD_ID=$(gh api "repos/$OWNER/$REPO/issues/<nr-fazy>" --jq .id)
gh api -X POST "repos/$OWNER/$REPO/issues/<nr-epica>/sub_issues" -F sub_issue_id="$CHILD_ID"
```

Weryfikacja:

```bash
gh api "repos/$OWNER/$REPO/issues/<nr-epica>/sub_issues" --jq '.[].number'
```

Błędy:
- `422` „already a sub-issue” → już podpięte, OK;
- `404` / funkcja niedostępna → `PARTIAL`; zostaw listę faz w treści epica i linię `Epik: #<nr>` w sub-issues; w raporcie zaznacz, że `cava-issue` nie wykryje trybu epica (szuka rodzica przez GraphQL `issue.parent`).

## Dodanie do projektu i kolumna

```bash
gh project item-add <nr-projektu> --owner <właściciel-projektu> --url "$URL" --format json --jq .id
bash scripts/set-project-status.sh <nr-issue> "Todo" "To do" "Backlog" "Ready" "Do zrobienia"
```

- `<właściciel-projektu>` to login organizacji lub użytkownika, do którego należy projekt (z kroku 2), nie zawsze właściciel repo.
- `item-add` dla issue już obecnego w projekcie zwraca istniejący element — można bezpiecznie powtórzyć.
- Kody `set-project-status.sh`: `0` przesunięto / już na miejscu, `3` brak kolumny lub issue poza projektem (informacja), `1` błąd API (zwykle brak zakresu `project` → `gh auth refresh -s project`).

## Gałąź epica

```bash
SLUG=<slug specyfikacji, kebab-case ASCII, maks. 40 znaków>
git fetch origin "$BASE"
git ls-remote --exit-code --heads origin "epic/<nr-epica>-$SLUG" && echo "już istnieje"
git push origin "refs/remotes/origin/$BASE:refs/heads/epic/<nr-epica>-$SLUG"
```

Nazwa musi zaczynać się od `epic/<nr-epica>-` — po tym `cava-issue` rozpoznaje gałąź epica. Istnieje już inna gałąź `epic/<nr-epica>-*` → nie twórz drugiej; zgłoś w raporcie.

## Publikacja specyfikacji (bramka, warianty B i C)

B — commit + push na `BASE` (tylko na wyraźną zgodę):

```bash
git switch "$BASE" && git pull --ff-only
git add <specyfikacja> <indeks modułu>
git commit -m "docs(specs): link issues for <slug>"
git push origin "$BASE"
```

Odrzucony push (chroniona gałąź) → przejdź do C.

C — PR ze specyfikacją:

```bash
git switch -c "docs/spec-<slug>" "origin/$BASE"
git add <specyfikacja> <indeks modułu>     # pliki z lokalnej kopii
git commit -m "docs(specs): add <slug> and link issues"
git push -u origin "docs/spec-<slug>"
gh pr create --base "$BASE" --head "docs/spec-<slug>" --title "docs(specs): <tytuł specyfikacji>" --body-file "$BODY"
```

Treść PR: ścieżka specyfikacji, lista utworzonych issue, zdanie, że `cava-issue` czeka na scalenie tego PR. Bez etykiet.

Jeśli katalog roboczy ma inne niezacommitowane zmiany — nie przełączaj gałęzi; zapisz zmiany specyfikacji i przejdź do wariantu A z wyjaśnieniem.
