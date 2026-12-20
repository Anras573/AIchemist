# Style & Formatting

## Project settings

Every `.csproj` (main and test projects) sets:

```xml
<TargetFramework>net10.0</TargetFramework>
<ImplicitUsings>enable</ImplicitUsings>
<Nullable>enable</Nullable>
```

For a **new** project use the current .NET LTS/STS in place of `net10.0` if a newer one is out. Never change the TFM, SDK or `<LangVersion>` of an existing project unless asked, and don't set C# newer than the TFM default. Test projects additionally set `<IsPackable>false</IsPackable>`.

## Language features (from `.editorconfig`)

- **File-scoped namespaces** (`namespace Foo.Bar;`), not block-scoped.
- **Primary constructors** preferred for classes that just capture constructor-injected dependencies (`public class Repository<T>(DbContext context)`).
- **Collection expressions**: `[]` for empty/new collections, `[.. source.Select(...)]` for building a list from a projection.
- **`var`** for locals (`csharp_style_var_*` are `true:silent`, so it is a preference, not enforced). Spell the type out when the right-hand side doesn't make it obvious.
- **Visibility**: least exposure — `private` > `internal` > `protected` > `public`. Only make a type `public` when another assembly needs it (e.g. entities exercised by a separate test project; the rules avoid `InternalsVisibleTo`).
- **Async naming**: async methods end in `Async` (`HandleAsync`, `ListAsync`).
- Expression-bodied members: accessors, indexers, properties → yes; constructors, methods, operators, local functions → no (use a block body).
- Pattern matching preferred over `as` + null-check or `is` + cast.
- `using` directives: `System.*` sorted first, one group (not separated by blank lines).
- 4-space indentation, braces on their own line (Allman-style via `csharp_new_line_before_open_brace = all`).

## Naming

| Symbol | Style | Example |
|---|---|---|
| Types, namespaces, methods, properties, events | PascalCase | `SessionCreationService` |
| Interfaces | `I` + PascalCase | `IEmailSender` |
| Type parameters | `T` + PascalCase | `TEntity` |
| Local variables, parameters | camelCase | `sessionId` |
| Private fields | `_camelCase` | `_players` |
| Private static fields | `s_camelCase` | `s_cache` |
| Constants (public or private) | PascalCase | `SignUpEndpoint` |
| Public static readonly fields | PascalCase | — |

## Copyable `.editorconfig`

[`example.editorconfig`](example.editorconfig) is the full config used in the source project (Rider/`dotnet new editorconfig`-generated, lightly reviewed). Copy it to the root of a new .NET repo as `.editorconfig`.
