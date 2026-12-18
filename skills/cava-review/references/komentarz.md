# Komentarz z wynikiem przeglądu

Pierwsza linia jest kontraktem — bez zmian formatu, bez dodatkowego tekstu w tej linii. Reszta dla człowieka i modelu implementującego. Sekcje bez treści pomiń.

```markdown
🤖 cava-review · CHANGES · 3f9c2a1e0b7d4c5a8e6f1b2c3d4e5f6a7b8c9d0e · gpt-5-codex · runda 2

**Werdykt:** CHANGES — 1 blokująca, 2 ważne, 1 drobna.
**Zakres:** przyrost od `a1b2c3d` (runda 1) + status uwag z rundy 1. Specyfikacja: `docs/specs/plan-zaladunku/2026-11-18-limity-wagowe-naczepy.md`, faza 2.
**Bramka:** `cava-gate` = success dla `3f9c2a1`.

### Uwagi z poprzedniej rundy
| # | Uwaga | Stan |
|---|---|---|
| R1-1 | brak walidacji wagi ujemnej | załatwiona (`LimitValidator.cs:42`) |
| R1-2 | test AC-04 nie sprawdza komunikatu | nie |

### Nowe uwagi
| # | Waga | Miejsce | Problem | Propozycja |
|---|---|---|---|---|
| R2-1 | blokująca | `src/Plan/LimitService.cs:88` | suma liczy naczepę dwa razy przy … | … |
| R2-2 | ważna | `tests/Plan/LimitServiceTests.cs` | brak testu EC-02 (pusta lista ładunków) | … |
| R2-3 | drobna | `src/Plan/LimitService.cs:12` | nazwa `tmp` | `sumaKg` |

### Pytania
- Czy limit dotyczy też przyczep bez rejestracji? Specyfikacja (BR-03) tego nie mówi.

### Założenia przeglądu
- Autor bez pola modelu w dzienniku — przyjęto, że to inny model (tryb runnera).
```

Zasady:

- Numeracja uwag `R<runda>-<n>` — model implementujący odpowiada na nie w komentarzu `🤖 cava-issue · Poprawki`.
- `APPROVE` może mieć uwagi drobne; nie może mieć blokujących ani ważnych.
- Bez diffu, bez pełnych logów, bez sekretów.
