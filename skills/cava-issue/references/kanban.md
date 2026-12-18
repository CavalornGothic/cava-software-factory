# Kanban — przesuwanie karty issue w GitHub Projects

Skrypt: `scripts/set-project-status.sh` w katalogu tego skilla. Uruchamiaj go z katalogu repozytorium (worktree), podając numer issue i **kandydatów** nazwy kolumny w kolejności preferencji. Porównanie ignoruje wielkość liter i spacje na brzegach.

## Kiedy i dokąd

| Moment | Kandydaci (domyślnie) | Gdy brak kolumny |
|---|---|---|
| Etap 1, po zajęciu issue | `"In progress" "In Progress" "W trakcie" "Doing"` | ostrzeżenie w logu, praca dalej |
| Etap 6, po oznaczeniu PR jako gotowego (Ready, zielona bramka) | `"Review" "Code review" "Do przeglądu" "In review"` | karta zostaje w In progress; informacja w raporcie |

Do kolumny **QA** kartę przesuwa `cava-merge` dopiero po scaleniu PR — nie ten skill.

Jeśli `AGENTS.md` lub `.ai/agentic.config.json` (`project.statuses`) podaje nazwy kolumn albo nazwę pola Status — użyj ich zamiast domyślnych. Inna nazwa pola: zmienna `CAVA_STATUS_FIELD`.

Przy `BLOCKED`, `NOT_READY` i `--plan-only` kanbanu nie zmieniaj (karta zostaje w In progress albo tam, gdzie była).

## Wywołanie

```bash
SKILL_DIR=<katalog tego skilla>     # np. .claude/skills/cava-issue
bash "$SKILL_DIR/scripts/set-project-status.sh" <nr> "In progress" "In Progress" "W trakcie" "Doing"
# …
bash "$SKILL_DIR/scripts/set-project-status.sh" <nr> "Review" "Code review" "Do przeglądu" "In review"
```

## Interpretacja wyniku

| Kod | Linie | Znaczenie | Co zrobić |
|---|---|---|---|
| 0 | `MOVED …` / `SAME …` | karta przesunięta (lub już była na miejscu) w co najmniej jednym projekcie | zapisz w logu kolumnę |
| 3 | `NONE …` / `SKIP …` | issue nie jest w projekcie albo projekt nie ma takiej kolumny | zapisz informację, nie traktuj jako błąd |
| 1 | komunikat na stderr | błąd API — najczęściej brak zakresu `project` w tokenie | ostrzeżenie w logu i raporcie z podpowiedzią `gh auth refresh -s project`; praca dalej |
| 2 | — | złe argumenty | popraw wywołanie |

Issue może należeć do kilku projektów — skrypt zmienia kolumnę w każdym, który ma pasującą opcję.

Skrypt **nie dodaje** issue do projektu. Jeśli issue nie jest w żadnym projekcie, to decyzja człowieka.

## Bez skryptu (gdy nie można go uruchomić)

1. Elementy projektów issue i bieżący status:
   ```bash
   gh api graphql -f o="$OWNER" -f r="$REPO" -F n=<nr> -f query='
     query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){issue(number:$n){
       projectItems(first:20){nodes{id project{id title}
         fieldValueByName(name:"Status"){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}'
   ```
2. Opcje pola Status projektu:
   ```bash
   gh api graphql -f p=<projectId> -f query='
     query($p:ID!){node(id:$p){... on ProjectV2{field(name:"Status"){
       ... on ProjectV2SingleSelectField{id options{id name}}}}}}'
   ```
3. Zmiana:
   ```bash
   gh project item-edit --id <itemId> --project-id <projectId> \
     --field-id <fieldId> --single-select-option-id <optionId>
   ```
