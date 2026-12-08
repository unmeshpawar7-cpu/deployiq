# 0007. MCP servers for tool integration, with approval-token-gated writes

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Agents need to read connected systems (documents, tickets). Approved actions need to write to the
same systems. A write must be impossible without a person's approval, even if an agent is
manipulated.

## Decision

Expose each connected system through a Model Context Protocol server:

- **Read tools** (`documents.search`, `documents.get_metadata`, `documents.get_history`,
  `tickets.search`, `tickets.get`) are available to agents.
- **Write tools** (`documents.restore`, `documents.set_retention_class`, `tickets.add_comment`)
  require an `approval_token` argument: a short-lived JWT signed by the core API with a key held in
  Key Vault, bound to the proposal id and the SHA-256 of the canonical arguments, and usable once
  (its `jti` is recorded by the server).
- Only the core API's workflow runner calls write tools.

## Consequences

- One standard interface any MCP client can use; the same integration surface serves reads and
  writes.
- The agent cannot produce a valid token, so a prompt injection cannot cause a write.
- The MCP servers must verify tokens and keep a used-token store.

## Alternatives considered

- **Direct REST calls from agents:** no standard; each agent handles auth on its own.
- **Separate write connector in the core API:** two integration paths to keep in step.
