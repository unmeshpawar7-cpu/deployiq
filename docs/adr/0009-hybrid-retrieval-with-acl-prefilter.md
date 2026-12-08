# 0009. Hybrid retrieval with tenant and access filters applied before ranking

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Identifiers such as document numbers match poorly in embedding space. Restricted documents must
never reach a prompt for a role that cannot see them. Top-k results are often near-duplicates.

## Decision

Retrieve with PostgreSQL full-text search and pgvector cosine similarity in parallel, both filtered
by `tenant_id` and the requester's roles (`acl_roles && :roles`) in the query itself; fuse the two
lists with reciprocal rank fusion; re-rank with MMR (λ ≈ 0.7); cap evidence by a token budget.
Every passage keeps its document and chunk ids for citations.

## Consequences

- Exact identifiers and paraphrases both retrieve well; permissions cannot leak through ranking.
- Two indexes to maintain (HNSW and GIN).
- Quality is measured with a labelled set (Recall@5, MRR) from Sprint 3.

## Alternatives considered

- **Vector-only top-k with post-filtering:** misses identifiers and can shrink results unpredictably.
- **A hosted reranker:** possible later if evaluation shows a gap.
