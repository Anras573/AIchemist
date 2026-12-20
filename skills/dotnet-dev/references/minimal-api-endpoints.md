# Minimal API Endpoints

No MVC controllers. Each HTTP operation is its own `internal static` class with a single `HandleAsync` method, using ASP.NET Core's minimal API parameter-binding to inject route values, the authenticated user, services, and a `CancellationToken`.

## Endpoint handler

- Class name: `<Verb><Feature>Endpoint` (`GetUpcomingSessionsEndpoint`, `SessionSignUpEndpoint`, `SessionRemovePlayerEndpoint`).
- One `public static async Task<IResult> HandleAsync(...)` method — parameters are resolved by the minimal API binder, not passed manually. Order: route/query parameters, `ClaimsPrincipal`/framework types, injected services, `CancellationToken` last.
- Response/request DTOs are `record` types (`internal` unless they must be public) declared **in the same file**, below the handler class — not in a shared `Dtos/` folder.
- Comment each non-obvious step (auth lookup, spec construction, save) with a short `//` line — these handlers read like a script.

```csharp
using DnDSessionPlanner.Server.Infrastructure.Specifications;
using DnDSessionPlanner.Server.Sessions.Specifications;
using Microsoft.EntityFrameworkCore;

namespace DnDSessionPlanner.Server.Sessions;

internal static class GetUpcomingSessionsEndpoint
{
    public static async Task<IResult> HandleAsync(
        AppDbContext db,
        TimeProvider timeProvider,
        CancellationToken cancellationToken)
    {
        var today = DateOnly.FromDateTime(timeProvider.GetUtcNow().UtcDateTime);
        var endDate = today.AddMonths(3);

        var spec = new SessionsByDateRangeSpecification(today, endDate, includePlayers: true);
        var sessions = await db.Sessions
            .WithSpecification(spec)
            .ToListAsync(cancellationToken);

        var response = sessions
            .Select(s => new SessionDto(
                s.Id.Value,
                s.Date,
                [.. s.Players.Select(p => new PlayerDto(p.Id.Value, p.Name))]))
            .ToList();

        return Results.Ok(response);
    }
}

internal record SessionDto(Guid Id, DateOnly Date, List<PlayerDto> Players);
internal record PlayerDto(Guid UserId, string Name);
```

Endpoints that need the current user read it off `ClaimsPrincipal` via `ClaimTypes.NameIdentifier`, then look it up with `UserManager<User>` — never trust a user ID passed in the request body:

```csharp
var userIdClaim = user.FindFirst(ClaimTypes.NameIdentifier)?.Value;
if (!Guid.TryParse(userIdClaim, out var userId))
{
    return Results.Unauthorized();
}
```

## Route registration

One static `<Feature>Endpoints` class per feature, with a `Map<Feature>Endpoints(this IEndpointRouteBuilder)` extension method. Route templates are `private const string` fields (never inline string literals repeated across the file).

```csharp
namespace DnDSessionPlanner.Server.Sessions;

internal static class SessionEndpoints
{
    private const string SignUpEndpoint = "/sessions/{sessionId}/signup";
    private const string RemovePlayerEndpoint = "/sessions/{sessionId}/remove";
    private const string GetSessionsEndpoint = "/sessions";

    public static IEndpointRouteBuilder MapSessionEndpoints(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet(GetSessionsEndpoint, GetUpcomingSessionsEndpoint.HandleAsync)
            .WithName("GetUpcomingSessions")
            .WithTags("Sessions")
            .WithDescription("Get upcoming D&D sessions for the next 3 months")
            .RequireAuthorization()
            .RequireRateLimiting("sessions")
            .Produces<List<SessionDto>>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized);

        // ...remaining endpoints follow the same chain shape

        return endpoints;
    }
}
```

Every mapped endpoint gets the full chain: `.WithName()`, `.WithTags("<Feature>")`, `.WithDescription()`, `.RequireAuthorization()` (unless intentionally anonymous), rate limiting where relevant, and `.Produces<T>(status)` for every status code the handler can return.

## Background work

Long-running or scheduled work (a nightly job, a polling loop) is a `BackgroundService`, not a hosted cron hack. Guard against overlapping runs with a `SemaphoreSlim`, and log (never silently swallow) exceptions at the loop boundary so one bad run doesn't kill the service:

```csharp
internal sealed class SessionCreationService(
    IServiceProvider serviceProvider,
    ILogger<SessionCreationService> logger,
    TimeProvider timeProvider) : BackgroundService
{
    private readonly SemaphoreSlim _semaphore = new(1, 1);

    private async Task RunAsync(CancellationToken cancellationToken)
    {
        if (!await _semaphore.WaitAsync(0, cancellationToken))
        {
            logger.LogWarning("Task is already running, skipping this execution");
            return;
        }

        try
        {
            using var scope = serviceProvider.CreateScope();
            // ... resolve scoped services and do the work
        }
        // Deliberate exception to "don't catch Exception": this is the top-level loop
        // boundary, and one failed run must not take down the host. Log with the cause.
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogError(ex, "Error occurred while running task");
        }
        finally
        {
            _semaphore.Release();
        }
    }
}
```
