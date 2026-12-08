// Sprint 1: the core API only proves that the solution builds and serves a liveness check.
// Tenants, cases, authentication and row-level security arrive in Sprint 2 (see docs/sprints).

var builder = WebApplication.CreateBuilder(args);

var app = builder.Build();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }))
   .WithName("GetLiveness");

app.Run();

/// <summary>Exposed so integration tests can host the API with WebApplicationFactory.</summary>
public partial class Program { }
