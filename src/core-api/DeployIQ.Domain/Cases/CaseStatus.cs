namespace DeployIQ.Domain.Cases;

/// <summary>
/// Lifecycle of a case, as designed in docs/prd.md. Transitions are enforced in Sprint 2.
/// </summary>
public enum CaseStatus
{
    /// <summary>Stored and acknowledged with 202 Accepted; investigation not started.</summary>
    Received = 0,

    /// <summary>The AI service is classifying the request and extracting entities.</summary>
    Triaging = 1,

    /// <summary>Agents are searching the knowledge base and reading connected systems.</summary>
    Investigating = 2,

    /// <summary>Findings and proposed actions wait for an Operator's decision.</summary>
    AwaitingApproval = 3,

    /// <summary>The core API is running approved actions.</summary>
    Executing = 4,

    /// <summary>Approved actions completed and the outcome is recorded.</summary>
    Resolved = 5,

    /// <summary>An Operator rejected the proposal; nothing was executed.</summary>
    Rejected = 6,

    /// <summary>No evidence, a tool failure or a budget limit: a person must take over.</summary>
    NeedsPerson = 7,
}
