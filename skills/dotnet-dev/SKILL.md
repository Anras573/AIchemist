---
name: dotnet-dev
description: |
  Personal C#/.NET conventions to apply when writing, generating, reviewing, or scaffolding .NET code — derived from the user's DnDSessionPlanner project (ASP.NET Core minimal APIs, vertical-slice architecture, EF Core with the specification pattern, xunit + NSubstitute). Trigger on "write this in C#", "write some C#", "add a minimal API endpoint", "add an entity", "add a domain model", "strongly-typed ID", "add a specification", "write xunit tests", "how do I structure a .NET feature", ".editorconfig for a C# project", or any request to write or review ASP.NET Core / EF Core / .NET code.
version: 1.0.0
---

# .NET Development Conventions

Personal C# conventions distilled from [`Anras573/DnDSessionPlanner`](https://github.com/Anras573/DnDSessionPlanner), an ASP.NET Core + EF Core + React (Aspire-hosted) app. Apply these when writing new .NET code or reviewing someone else's.

**Precedence:** the target repo's own `.editorconfig`/`CLAUDE.md`/existing code first, then the `dotnet-standards` skill (load it if it is not already in context), then this skill. Where this skill and the standards disagree, the standards win — this skill adds structure and examples on top of them, it does not override them. In particular: least-exposure visibility, no wrapper abstractions over `DbContext`, NSubstitute over Moq for new projects, and the standards' testing guidance.

## Architecture

Organize by **feature (vertical slice), not by technical layer**. There is no top-level `Controllers/`, `Services/`, or `Repositories/` folder — each feature folder (e.g. `Sessions/`, `Users/`, `Auth/`) owns its entities, endpoints, and specifications together:

```
Sessions/
  Session.cs                    # entity
  SessionId.cs                  # strongly-typed ID + EF value converter
  SessionEndpoints.cs           # route registration
  GetUpcomingSessionsEndpoint.cs
  SessionSignUpEndpoint.cs
  SessionRemovePlayerEndpoint.cs
  Specifications/
    SessionByIdSpecification.cs
    SessionsByDateRangeSpecification.cs
```

Cross-cutting infrastructure (specification base class, email, validation attributes) lives in `Infrastructure/`.

## Quick reference

| Concern | Convention | Details |
|---|---|---|
| Project setup | `net10.0` (or current LTS), `ImplicitUsings=enable`, `Nullable=enable` | [style-and-formatting.md](references/style-and-formatting.md) |
| Formatting/naming | file-scoped namespaces, primary constructors, collection expressions, `_camelCase` private fields | [style-and-formatting.md](references/style-and-formatting.md) |
| Entities & value objects | sealed class, private setters, static `Create()` factory, strongly-typed IDs; `bool` for simple no-ops, FluentResults/OneOf when the failure reason matters | [domain-modeling.md](references/domain-modeling.md) |
| HTTP endpoints | one `internal static` class per endpoint with a `HandleAsync` method, minimal APIs, `Map<Feature>Endpoints` extension | [minimal-api-endpoints.md](references/minimal-api-endpoints.md) |
| Queries & persistence | inject `DbContext` directly (no repository wrapper); reusable queries as `Specification<T>` applied with `WithSpecification`; no ad-hoc LINQ filters in endpoints | [data-access.md](references/data-access.md) |
| Tests | xunit, NSubstitute only for external dependencies, AAA, behavior-named tests, one behavior per test; on .NET 10+ don't add `public partial class Program { }` for `WebApplicationFactory<Program>` | [testing.md](references/testing.md) |

Load the linked reference file for the area you're touching rather than re-deriving the pattern from scratch — each one carries real (trimmed) code from the source project.

## Workflow

1. **New feature** → create a feature folder; add the entity/value object first ([domain-modeling.md](references/domain-modeling.md)), then the endpoint(s) ([minimal-api-endpoints.md](references/minimal-api-endpoints.md)), then a specification if the endpoint needs a non-trivial query ([data-access.md](references/data-access.md)).
2. **New entity** → sealed class, private EF Core constructor, private "real" constructor, public static `Create()` factory, encapsulated collections. Give it a strongly-typed ID if it's an aggregate root.
3. **New endpoint** → `internal static class` named `<Verb><Feature>Endpoint` with a single `public static async Task<IResult> HandleAsync(...)` method; register it in `<Feature>Endpoints.MapXEndpoints`; response DTOs are `record`s declared at the bottom of the same file (`internal` unless they must be public).
4. **New query** → a `Specification<T>` subclass in `Specifications/` when the query is reused or non-trivial; a one-off trivial lookup may use `DbContext` directly.
5. **Tests** → one behavior per test, named by behavior (follow the project's existing naming; default `WhenXThenY`), Arrange-Act-Assert, one assertion where practical, `[Theory]` for multiple outcomes of one precondition, plain `Assert.*` unless FluentAssertions is already used, NSubstitute only for external dependencies. See [testing.md](references/testing.md).
6. **New project** → copy [`references/example.editorconfig`](references/example.editorconfig) as the repo's `.editorconfig`.

## When this skill does NOT apply

If the target repo already has its own established conventions (different architecture, a documented style guide, an existing `.editorconfig` with different rules), follow the repo's own conventions instead — this skill encodes one person's preferences for greenfield or unopinionated code, not a mandate to reformat someone else's codebase.
