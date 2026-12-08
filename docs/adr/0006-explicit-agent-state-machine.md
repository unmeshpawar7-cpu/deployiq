# 0006. An explicit state machine for agent orchestration

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

The investigation flow is fixed: triage → knowledge → investigate → propose. Human approval lives
in the core API, not in the agent runtime. Every step must be traceable, capped and evaluable.

## Decision

Write a small orchestrator in Python: typed state (Pydantic), one function per step, a cap on model
calls, tool calls and tokens per case, a timeout per step, and a trace record per step in
`ai.agent_steps`. Each step's model output is validated against a schema before the next step runs.

## Consequences

- Easy to read, test and evaluate step by step; no framework behaviour to work around.
- Branching flows later may justify a framework; the state model is kept compatible with that.

## Alternatives considered

- **LangGraph:** strong for branching graphs, checkpoints and interrupts. Revisit if the flow
  starts to branch or loop; worth learning separately because FDE job posts ask for it.
- **A free-running tool-calling loop:** least code, but hard to cap, trace and evaluate.
