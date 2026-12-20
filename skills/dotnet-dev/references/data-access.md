# Data Access: DbContext + Specification

`DbContext` already is a repository and a unit of work, so **don't wrap it** in `IRepository<T>` (the standards say: no abstractions unless for external dependencies or testing, and don't wrap existing abstractions). Endpoints inject the `DbContext` directly. Reusable or non-trivial queries live in a small `Specification<T>` type per query shape, so filter logic isn't scattered as ad-hoc LINQ across handlers.

For tests, never mock `DbContext` and never use the EF Core in-memory provider (it doesn't enforce constraints or translate queries like a real database). Run against the real database engine in a [Testcontainers](https://dotnet.testcontainers.org/) container, wired into `WebApplicationFactory`.

## Specification pattern

`Specification<T>` is an abstract base with an abstract `Criteria` expression, an optional ordering, and an `Includes` list populated via a protected `AddInclude` helper. A `WithSpecification` extension applies it to any `IQueryable<T>`:

```csharp
using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;

namespace DnDSessionPlanner.Server.Infrastructure.Specifications;

internal abstract class Specification<T>
{
    private readonly List<Expression<Func<T, object>>> _includes = [];

    public abstract Expression<Func<T, bool>> Criteria { get; }
    public virtual Expression<Func<T, object>>? OrderBy => null;
    public IReadOnlyList<Expression<Func<T, object>>> Includes => _includes;

    protected void AddInclude(Expression<Func<T, object>> includeExpression)
        => _includes.Add(includeExpression);
}

internal static class SpecificationQueryExtensions
{
    public static IQueryable<T> WithSpecification<T>(this IQueryable<T> query, Specification<T> specification)
        where T : class
    {
        query = query.Where(specification.Criteria);

        foreach (var include in specification.Includes)
        {
            query = query.Include(include);
        }

        return specification.OrderBy is { } orderBy ? query.OrderBy(orderBy) : query;
    }
}
```

Usage in an endpoint: `await db.Sessions.WithSpecification(spec).ToListAsync(cancellationToken)`. Add `.AsNoTracking()` for read-only endpoints, and call `db.SaveChangesAsync(cancellationToken)` yourself after mutations.

Each distinct query shape gets its own `sealed class` in a `Specifications/` subfolder of the feature, named `<Entity>By<Criteria>Specification`. Filter values are constructor parameters; eager-loading is an opt-in `bool includeX = false` parameter that calls `AddInclude` conditionally:

```csharp
using System.Linq.Expressions;
using DnDSessionPlanner.Server.Infrastructure.Specifications;

namespace DnDSessionPlanner.Server.Sessions.Specifications;

internal sealed class SessionByIdSpecification : Specification<Session>
{
    private readonly SessionId _sessionId;

    public SessionByIdSpecification(SessionId sessionId, bool includePlayers = false)
    {
        _sessionId = sessionId;

        if (includePlayers)
        {
            AddInclude(s => s.Players);
        }
    }

    public override Expression<Func<Session, bool>> Criteria => s => s.Id == _sessionId;
}
```

```csharp
internal sealed class SessionsByDateRangeSpecification : Specification<Session>
{
    private readonly DateOnly _startDate;
    private readonly DateOnly _endDate;

    public SessionsByDateRangeSpecification(DateOnly startDate, DateOnly endDate, bool includePlayers = false)
    {
        _startDate = startDate;
        _endDate = endDate;

        if (includePlayers)
        {
            AddInclude(s => s.Players);
        }
    }

    public override Expression<Func<Session, bool>> Criteria =>
        s => s.Date >= _startDate && s.Date <= _endDate;

    public override Expression<Func<Session, object>> OrderBy => s => s.Date;
}
```

`Includes` is typed `Expression<Func<T, object>>`, which can't express `ThenInclude`. If a query needs nested includes, either use `AsSplitQuery`/projection in the endpoint, or extend the base with a string-based include.

## When to add a new specification vs. reuse one

Add a new specification class per distinct filter shape. Don't add optional parameters to bend one specification into covering unrelated queries — a `SessionByIdSpecification` and a `SessionsByDateRangeSpecification` are separate types even though both query `Session`. A one-off lookup used in a single place can stay inline on the `DbContext`; extract a specification when the query is reused or growing.
