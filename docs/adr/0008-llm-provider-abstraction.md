# 0008. An LLM provider interface with a deterministic fake

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Tests must not call a hosted model. Tenants may use different providers. Token use, cost, latency
and retries must be measured in one place.

## Decision

Define a provider interface (`complete(messages, tools, response_schema)`) with adapters for
OpenAI, Anthropic and a deterministic **fake** that returns scripted responses. All structured
output is validated with Pydantic; on validation failure the gateway retries once with the errors,
then fails the step to `NeedsPerson`. The gateway records tokens, cost and latency per call.

## Consequences

- CI is fast and free; hosted-model evaluations run nightly.
- Adding a provider is one adapter.

## Alternatives considered

- **A framework's built-in model client:** hides retry and token behaviour that must be measured.
