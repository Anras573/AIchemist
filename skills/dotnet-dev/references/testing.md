# Testing Conventions

Two test projects: `<Project>.Tests` for fast unit tests against domain/pure logic, `<Project>.IntegrationTests` for full-stack HTTP tests through a `WebApplicationFactory`. These follow the testing guidance in the `dotnet-standards` skill; this file adds the project layout and examples.

## Framework

- **xunit**. Plain `Assert.*` unless FluentAssertions/AwesomeAssertions is already used in the solution.
- **NSubstitute** for new projects; use whatever mocking library the solution already has (Moq included). Avoid mocks where a real object works.
- Test `.csproj` adds `<Using Include="Xunit" />` as a global using, so individual files don't need `using Xunit;`.
- Same `Nullable=enable` / `ImplicitUsings=enable` as the main project, plus `IsPackable=false`.

## Unit tests

- Mirror the class under test: `Session` → `SessionTests`.
- Name tests by behavior, following the project's existing convention. Default: `WhenXThenY`-style (`WhenSigningUpTwiceThenSecondSignUpReturnsFalse`). If the repo already uses `Method_Scenario_Expected`, keep it.
- One behavior per test. Prefer one assertion; for multiple outcomes of one precondition use `[Theory]`/`[InlineData]`, and for multiple preconditions write a test each.
- `// Arrange` / `// Act` / `// Assert` comment sections, even for one-liners. No branching inside tests.
- Assert on outcomes and observable state (`Assert.True`, `Assert.Single`, `Assert.Contains`, `Assert.Empty`, `Assert.Throws<T>`), not on internal implementation details.

```csharp
using DnDSessionPlanner.Server.Sessions;
using DnDSessionPlanner.Server.Users;

namespace DnDSessionPlanner.Server.Tests;

public class SessionTests
{
    [Fact]
    public void WhenNewUserSignsUpThenSignUpReturnsTrue()
    {
        // Arrange
        var session = Session.Create(new DateOnly(2026, 1, 15));
        var user = User.Create("John Doe", "john@example.com");

        // Act
        var result = session.SignUp(user);

        // Assert
        Assert.True(result);
    }

    [Fact]
    public void WhenNewUserSignsUpThenUserIsAPlayer()
    {
        // Arrange
        var session = Session.Create(new DateOnly(2026, 1, 15));
        var user = User.Create("John Doe", "john@example.com");

        // Act
        session.SignUp(user);

        // Assert
        Assert.Contains(user, session.Players);
    }

    [Fact]
    public void WhenSignUpUserIsNullThenThrowsArgumentNullException()
    {
        // Arrange
        var session = Session.Create(new DateOnly(2026, 1, 15));

        // Act & Assert
        Assert.Throws<ArgumentNullException>(() => session.SignUp(null!));
    }
}
```

Cover, for every public mutator: the happy path, the "already in that state" no-op path, and the null-argument guard.

## Integration tests

- One test class per endpoint: `<Endpoint>Tests` (`SessionSignUpEndpointTests`).
- Shared `CustomWebApplicationFactory` (points the app at a Testcontainers-managed database of the same engine as production, plus test config; never the EF Core in-memory provider) and a `ClientFactory` helper that hands back an authenticated `HttpClient` so individual tests don't repeat login boilerplate.
- A `TestDataSeeder` populates known fixtures rather than each test hand-rolling entities inline.
- Tests must run in any order and in parallel: no shared mutable static state; randomize any disk paths.
- **Don't add `public partial class Program { }`.** On .NET 10+ the generated `Program` class is already accessible to test projects, so `WebApplicationFactory<Program>` works as-is (analyzer ASP0027 flags the declaration as unnecessary). Only add it when the project targets .NET 9 or earlier.

## Mocking

Mock only external dependencies (`IEmailSender`, an HTTP client abstraction), never the code under test, and never `DbContext` — use a real database via Testcontainers, not the in-memory provider. Entities are constructed directly via their `Create` factory since they have no external dependencies:

```csharp
var emailSender = Substitute.For<IEmailSender>();
```
