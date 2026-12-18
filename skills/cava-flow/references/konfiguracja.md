# Konfiguracja cava-flow

## Runner — `.ai/agentic.config.json` → `flow`

```json
{
  "flow": {
    "maxReviewRounds": 3,
    "maxSteps": 30,
    "cleanupAfterEpicMerge": true,
    "roles": {
      "author": {
        "model": "claude-opus-5-5",
        "command": ["claude", "-p", "{prompt}"],
        "prompt": "/{skill} {args}"
      },
      "reviewer": {
        "model": "gpt-5-codex",
        "command": ["codex", "exec", "-c", "sandbox_workspace_write.network_access=true", "--full-auto", "{prompt}"],
        "prompt": "${skill} {args}"
      }
    }
  }
}
```

| Pole | Domyślnie | Opis |
|---|---|---|
| `maxReviewRounds` | 3 | rundy `CHANGES` (kod albo specyfikacja) bez akceptacji, po których jest STOP; czyta też `cava-next` |
| `maxSteps` | 30 | limit kroków jednego uruchomienia runnera |
| `cleanupAfterEpicMerge` | `true` | po scaleniu sub-issue do `epic/*` runner uruchamia `cava-cleanup <pr>` rolą autora |
| `roles.<rola>.model` | brak | identyfikator modelu przekazywany jako `CAVA_MODEL`; trafia do nagłówków komentarzy — po nim rozpoznawany jest autor. Bez niego model sam podaje swoją nazwę |
| `roles.<rola>.command` | `claude -p {prompt}` / `codex exec {prompt}` | polecenie harnessu jako tablica; `{prompt}` zastępowany treścią polecenia |
| `roles.<rola>.prompt` | `/{skill} {args}` / `${skill} {args}` | jak wywołać skill w danym harnessie (`/` w Claude Code, `$` w Codex) |

Model autora i recenzenta **muszą być różne** — inaczej `cava-review` zwróci `NOT_ALLOWED`, a `cava-next` nie dopuści scalenia. Składnia trybu bez interakcji zmienia się między wersjami harnessów — sprawdź `claude --help` i `codex exec --help` w wersji używanej w projekcie.

## Hook — `.claude/settings.json`

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|PowerShell",
        "hooks": [
          {
            "type": "command",
            "command": "pwsh -NoProfile -NonInteractive -File \"$CLAUDE_PROJECT_DIR/.claude/skills/cava-flow/scripts/cava-guard.ps1\"",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
```

Decyzje hooka:

| Polecenie | Decyzja | W runnerze (`CAVA_FLOW=1`) |
|---|---|---|
| `git add -A`, `git add --all`, `git add .` | deny | deny |
| `git push --force`, `-f`, `--force-with-lease`, `+refspec` | deny | deny |
| `gh … --admin` | deny | deny |
| `gh pr merge`, `gh api …/pulls/<n>/merge` | ask | deny |
| `git push` na gałąź bazową (jawny refspec albo bieżąca gałąź = bazowa) | ask | deny |

`ask` oznacza, że człowiek potwierdza polecenie w interfejsie — tak przechodzi scalenie w `/cava-merge` i push statusu specyfikacji na gałąź bazową. Hook analizuje tekst polecenia: nie zastępuje ochrony gałęzi w GitHubie (branch protection) — włącz ją na gałęzi bazowej.

## Codex

Codex nie korzysta z hooka Claude Code. Najbliższy odpowiednik to reguły wykonywania poleceń (pliki `.rules` z `prefix_rule`, np. w `~/.codex/rules/`) — dopasowują **prefiks** polecenia, więc łapią `gh pr merge` i `git add -A`, ale nie `git push origin x --force` (flaga na końcu). Przykład (sprawdź składnię w dokumentacji swojej wersji Codex):

```python
prefix_rule(pattern = ["gh", "pr", "merge"], decision = "prompt", justification = "Scalenie PR tylko przez człowieka (/cava-merge).")
prefix_rule(pattern = ["git", "add", ["-A", "--all", "."]], decision = "forbidden", justification = "Dodawaj pliki jawnie.")
prefix_rule(pattern = ["git", "push", ["--force", "-f", "--force-with-lease"]], decision = "forbidden", justification = "Bez wymuszania.")
```

Dodatkowo skill `cava-merge` ma w swoim pliku dla Codex (`openai.yaml`) ustawienie `policy.allow_implicit_invocation: false`, a ochrona gałęzi bazowej w GitHubie jest ostatnią linią obrony.
