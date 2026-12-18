# Logowanie w środowisku Testing — wersja uniwersalna

Przeglądarka agenta nie zaloguje się przez Windows/AD, Entra ID ani inny zewnętrzny dostawca. Dlatego w środowisku `Testing` (i **tylko** tam) aplikacja dostaje prosty, przewidywalny sposób logowania jako użytkownik testowy o wybranej roli. Skill rozpoznaje, jak aplikacja loguje dziś, i dobiera wariant.

## Rozpoznanie (krok discovery)

Przeszukaj `Program.cs` / `Startup.cs` i rozszerzenia rejestracji usług:

| Znalezione | Typ | Wariant |
|---|---|---|
| `AddNegotiate`, `AddWindowsAuthentication`, `IISDefaults`, `UseWindowsAuthentication` | Windows / AD | **A** — testowy schemat cookie |
| `AddMicrosoftIdentityWebApp`, `AddOpenIdConnect`, `AddJwtBearer` (frontend), `AddAzureAD…` | Entra ID / OIDC | **A** |
| inny zewnętrzny (`AddGoogle`, SAML, własny SSO) | zewnętrzny | **A** |
| `AddDefaultIdentity`, `AddIdentity<…>`, `AddIdentityCore`, własny formularz logowania + `AddCookie` | konta w aplikacji | **B** — konta testowe w danych |
| brak uwierzytelniania | — | **C** — nic do zrobienia |

Zapisz też: czy jest `FallbackPolicy`/`RequireAuthenticatedUser`, jakie role/polityki są używane (`[Authorize(Roles=…)]`, `AddPolicy`), czy kod czyta konkretne claimy (np. `User.Identity.Name` w formacie `DOMENA\login`, `oid`, `preferred_username`) i czy użytkownik jest dopasowywany do tabeli w bazie. Użytkownicy testowi muszą mieć takie same claimy, jakich szuka kod.

## Wspólne dla wszystkich wariantów — blok Testing w Program.cs

```csharp
if (builder.Environment.IsEnvironment("Testing"))
{
    // Poza Development ASP.NET nie serwuje static web assets z bibliotek (CSS izolacji Blazora, _content/*).
    builder.WebHost.UseStaticWebAssets();
    builder.AddCavaTestAuthentication();   // tylko wariant A
}
```

I po `var app = builder.Build();` (wariant A):

```csharp
if (app.Environment.IsEnvironment("Testing"))
{
    app.MapCavaTestLogin();
}
```

Plik `appsettings.Testing.json` (wersjonowany, **bez sekretów** — connection string przychodzi ze zmiennej środowiskowej ustawianej przez `app-up`):

```json
{
  "Logging": { "LogLevel": { "Default": "Information", "Microsoft.AspNetCore": "Warning" } },
  "CavaTestUsers": [
    { "Key": "admin",    "Name": "DOMENA\\test.admin",    "DisplayName": "Test Admin",    "Roles": [ "Admin" ] },
    { "Key": "operator", "Name": "DOMENA\\test.operator", "DisplayName": "Test Operator", "Roles": [ "Operator" ] },
    { "Key": "viewer",   "Name": "DOMENA\\test.viewer",   "DisplayName": "Test Viewer",   "Roles": [] }
  ]
}
```

Role, format `Name` i dodatkowe claimy dopasuj do tego, co znalazłeś w discovery.

## Wariant A — testowy schemat cookie (Windows/AD, Entra, inny zewnętrzny)

Nowy plik w projekcie aplikacji, np. `Testing/CavaTestAuthentication.cs`:

```csharp
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;

namespace <Namespace>.Testing;

/// Uwierzytelnianie WYŁĄCZNIE dla środowiska Testing (QA UI przez agenta).
/// Rejestrowane tylko w bloku IsEnvironment("Testing") w Program.cs.
public static class CavaTestAuthentication
{
    public const string Scheme = "CavaTest";

    public static WebApplicationBuilder AddCavaTestAuthentication(this WebApplicationBuilder builder)
    {
        // Wywołane PO rejestracji uwierzytelniania aplikacji — nadpisuje schematy domyślne.
        builder.Services.AddAuthentication(o =>
            {
                o.DefaultScheme = Scheme;
                o.DefaultAuthenticateScheme = Scheme;
                o.DefaultChallengeScheme = Scheme;
                o.DefaultSignInScheme = Scheme;
                o.DefaultSignOutScheme = Scheme;
            })
            .AddCookie(Scheme, o =>
            {
                o.LoginPath = "/__test/login";
                o.Cookie.Name = "cava-test-auth";
            });
        return builder;
    }

    public static WebApplication MapCavaTestLogin(this WebApplication app)
    {
        app.MapGet("/__test/login", async (HttpContext ctx, IConfiguration cfg, string? user, string? returnUrl) =>
        {
            var users = cfg.GetSection("CavaTestUsers").Get<List<TestUser>>() ?? new List<TestUser>();
            if (string.IsNullOrEmpty(user))
                return Results.Content(string.Join("<br>", users.Select(u =>
                    $"<a href=\"/__test/login?user={u.Key}&returnUrl={Uri.EscapeDataString(returnUrl ?? "/")}\">{u.Key}</a>")), "text/html");

            var u = users.FirstOrDefault(x => x.Key == user);
            if (u is null) return Results.NotFound($"Brak użytkownika testowego '{user}'");

            var claims = new List<Claim> { new(ClaimTypes.Name, u.Name), new(ClaimTypes.NameIdentifier, u.Name), new("name", u.DisplayName) };
            claims.AddRange(u.Roles.Select(r => new Claim(ClaimTypes.Role, r)));
            foreach (var (type, value) in u.Claims) claims.Add(new Claim(type, value));

            await ctx.SignInAsync(Scheme, new ClaimsPrincipal(new ClaimsIdentity(claims, Scheme)));
            var target = returnUrl is not null && Uri.IsWellFormedUriString(returnUrl, UriKind.Relative) ? returnUrl : "/";
            return Results.LocalRedirect(target);
        }).AllowAnonymous();

        app.MapGet("/__test/logout", async (HttpContext ctx) =>
        {
            await ctx.SignOutAsync(Scheme);
            return Results.LocalRedirect("/__test/login");
        }).AllowAnonymous();
        return app;
    }

    private sealed class TestUser
    {
        public string Key { get; set; } = "";
        public string Name { get; set; } = "";
        public string DisplayName { get; set; } = "";
        public string[] Roles { get; set; } = [];
        public Dictionary<string, string> Claims { get; set; } = new();
    }
}
```

Uwagi:
- Kod zakłada C# 12 (`[]`); na starszym C# zamień `[]` na `Array.Empty<string>()`.
- Starsze projekty (bez minimal API / `WebApplication`) — ten sam pomysł jako mały kontroler `[AllowAnonymous]` w `#if`/rejestracji warunkowej dla Testing.
- Endpointy lub polityki z jawnie wskazanym schematem (`[Authorize(AuthenticationSchemes = NegotiateDefaults.AuthenticationScheme)]`, `policy.AddAuthenticationSchemes(...)`) ominą schemat testowy — wypisz je w raporcie; w Testing trzeba do nich dodać `CavaTest` albo zostawić je poza zakresem QA.
- Blazor: `AuthenticationStateProvider` czyta `HttpContext.User`, więc po zalogowaniu cookie komponenty widzą użytkownika testowego bez zmian.

**Logowanie w QA:** `agent-browser open "<url>/__test/login?user=operator&returnUrl=/sciezka"`.

## Wariant B — konta testowe w danych (logowanie formularzem aplikacji)

Kodu uwierzytelniania nie zmieniasz. Potrzebne są konta testowe w efemerycznej bazie:
- najlepiej seeder w aplikacji uruchamiany tylko w Testing (np. `if (app.Environment.IsEnvironment("Testing")) await TestDataSeeder.SeedAsync(app.Services);`) używający `UserManager.CreateAsync(user, haslo)` i `AddToRoleAsync` — hasła z `appsettings.Testing.json` (to tylko efemeryczna baza testowa, ale nadal nie używaj haseł prawdziwych kont);
- w `config.json` ustaw `migrate: "app"`, jeśli seeder działa przy starcie aplikacji.

**Logowanie w QA:** formularz logowania przez `agent-browser fill`/`click` albo `agent-browser auth save/login` (zapamiętane dane w sejfie narzędzia, lokalnie).

## Wariant C — brak uwierzytelniania

Tylko `UseStaticWebAssets()` w bloku Testing.

## Bezpieczeństwo — obowiązkowe

- Rejestracja schematu i endpointów **wyłącznie** w blokach `IsEnvironment("Testing")`. Nigdy `IsDevelopment()`, nigdy flagą z konfiguracji.
- Środowisko produkcyjne nie może mieć `ASPNETCORE_ENVIRONMENT=Testing` — dopisz to do „Granic” w `AGENTS.md`.
- Zalecany test (jeśli projekt testów ma `Microsoft.AspNetCore.Mvc.Testing`): `WebApplicationFactory` w środowisku `Production` → `GET /__test/login` zwraca 404. To zabezpiecza przed przypadkowym przeniesieniem wywołań poza blok Testing.
