# Komentarz dziennika w PR

Jeden komentarz po każdym commicie (i po każdym przebiegu bramki). Pierwsza linia jest kontraktem (czytają ją `cava-review` i `cava-next`): bez backticków, model = `CAVA_MODEL` albo Twój identyfikator modelu. Pisz jak w rozmowie z recenzentem — konkretnie, w pierwszej osobie, bez lania wody. Pola bez treści pomiń.

```markdown
🤖 cava-issue · <Plan | RED | GREEN | Bramka | Publikacja | Poprawki | Konflikty | Blokada> · <krótki sha> · <model>

**Co zrobiłem:** 1–3 zdania.
**Dlaczego tak:** decyzje, odrzucone alternatywy, założenia (oznacz: potwierdzone / założenie).
**Wynik:** polecenie → PASS/FAIL (RED, GREEN, Bramka); dla Bramki tabela poniżej.
**Problemy:** co nie zadziałało i jak to obszedłem (lub „brak”).
**Dalej:** następny krok.
```

## Wskazówki dla poszczególnych etapów

- **Plan** — źródło wymagań (specyfikacja + faza albo issue), interpretacja etykiet (typ, moduł), zakres i poza zakresem, lista testów RED z kryteriami, polecenia bramki, ryzyka; ostrzeżenia ze startu (np. specyfikacja w statusie Szkic, brak zakresu `project`).
- **RED** — stan bazowy (ile testów padało przed zmianą), nowe testy → kryteria (`AC-03`), dowód, że padają z właściwego powodu.
- **GREEN** — co zmieniono w kodzie i dlaczego właśnie tam; zmiana kierunku względem planu, jeśli była.
- **Bramka** — tabela:

  | Krok | Polecenie | Wynik |
  |---|---|---|
  | build | `…` | PASS |
  | unit | `…` | PASS (124/124) |
  | integration | — | NOT_RUN (brak Dockera) |

- **Publikacja** — na co recenzent ma zwrócić uwagę, odstępstwa od specyfikacji, miejsca zgadywania, kolumna na kanbanie.
- **Poprawki** — tabela `# | Odpowiedź` dla uwag `R<n>-<k>` z ostatniego `cava-review` (poprawione: gdzie / odrzucone: dlaczego), wynik bramki, prośba o kolejną rundę przeglądu.
- **Konflikty** — z czym był konflikt, jak rozstrzygnięty, wynik bramki; nowy commit wymaga przeglądu przyrostowego.
- **Blokada** — który krok, dowód, czy problem istniał w stanie bazowym, czego potrzeba od człowieka.

Nie wklejaj diffu, pełnych logów, sekretów ani connection stringów.
