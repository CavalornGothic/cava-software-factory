# check-agents — co sprawdza i jak

Cztery implementacje w `scripts/` (`.ps1`, `.mjs`, `.py`, `.sh`) sprawdzają to samo i dają identyczny wynik. Wybierz według stacku (tabela w SKILL.md, krok 2), skopiuj do `.ai/scripts/` i uruchamiaj z katalogu głównego repo.

Kod wyjścia: `0` = brak błędów (ostrzeżenia dozwolone), `1` = są błędy. Dzięki temu skrypt da się później podpiąć do CI jako krok, który zatrzymuje pipeline.

## Reguły

| # | Reguła | Poziom |
|---|---|---|
| 1 | Główny `AGENTS.md` istnieje | błąd |
| 2 | Rozmiar głównego `AGENTS.md`: > 10 KB ostrzeżenie, > 24 KB błąd | ostrz. / błąd |
| 3 | Rozmiar zagnieżdżonych `AGENTS.md`: > 6 KB ostrzeżenie, > 12 KB błąd | ostrz. / błąd |
| 4 | Każda ścieżka wskazana w `AGENTS.md` istnieje | błąd |
| 5 | Każdy `CLAUDE.md` zawiera wyłącznie `@AGENTS.md` | błąd |
| 6 | W katalogu głównym jest `CLAUDE.md` lub `.claude/CLAUDE.md` | ostrzeżenie |
| 7 | Linki w `.ai/lessons/README.md` prowadzą do istniejących plików | błąd |
| 8 | Każdy plik tematyczny w `.ai/lessons/` jest wpisany do indeksu | ostrzeżenie |
| 9 | `.ai/lessons/inbox.md` ma ≤ 30 wpisów (`### `) | ostrzeżenie |

Dlaczego takie progi: Claude Code ostrzega przy `CLAUDE.md` powyżej ok. 40 tys. znaków, a Codex ucina wszystko powyżej 32 KiB bez ostrzeżenia. Limit 24 KB zostawia zapas, a 10 KB to sygnał, że router zaczyna puchnąć. Progi są na górze każdego skryptu — zmieniaj je tam, we wszystkich wariantach tak samo.

Pomijane katalogi: `.git`, `node_modules`, `bin`, `obj`, `dist`, `build`, `.next`, `vendor`, `.venv`, `venv`, `target`, `__pycache__`.

## Co skrypt uznaje za ścieżkę (reguła 4)

Bierze tekst w backtickach (`` `…` ``) i cele linków Markdown (`](…)`), a następnie:

- **pomija**: tekst ze spacją (czyli komendy, np. `` `dotnet build X.sln` ``), URL-e (`://`), `mailto:`, kotwice `#…`, tekst zaczynający się od `@` lub `-`, placeholdery z `{ } < > * ? $ |` oraz `YYYY`,
- **obcina** kotwicę (`plik.md#sekcja`) i numer linii (`plik.cs:42`, `plik.cs:10-20`),
- **sprawdza** tylko to, co zawiera `/` albo kończy się na `.md`,
- szuka najpierw względem katalogu danego `AGENTS.md`, potem względem katalogu głównego; ścieżka zaczynająca się od `/` — tylko od katalogu głównego.

Konsekwencja dla pisania `AGENTS.md`: ścieżki do plików i katalogów pisz w backtickach — wtedy są pilnowane. Szablony z placeholderem (`docs/specs/{modul}/`) są pomijane celowo.

## Sprawdzenie ręczne (gdy nie da się uruchomić skryptu)

1. Zmierz rozmiar każdego `AGENTS.md` w bajtach i porównaj z progami.
2. Wypisz ścieżki według reguł powyżej i sprawdź istnienie każdej.
3. Sprawdź, że każdy `CLAUDE.md` ma po usunięciu pustych linii dokładnie jedną linię `@AGENTS.md`.
4. Porównaj zawartość `.ai/lessons/` z linkami w `README.md`; policz nagłówki `### ` w `inbox.md`.

W raporcie zaznacz, że weryfikacja była ręczna i dlaczego.

## Uwagi do wariantów

- **PowerShell**: plik zapisany jako UTF-8 z BOM, żeby polskie znaki działały też w Windows PowerShell 5.1. Działa w `pwsh` 7+ na Windows, Linux i macOS.
- **Bash**: zgodny z bash 3.2 (domyślny na macOS) — bez `mapfile` i tablic asocjacyjnych.
- **Node**: wymaga Node 18+; tylko moduły wbudowane.
- **Python**: 3.8+; tylko biblioteka standardowa.
