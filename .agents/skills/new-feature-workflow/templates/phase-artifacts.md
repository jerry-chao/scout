# Phase Artifacts Ledger

Use this file as the per-change artifact registry at `openspec/changes/<change-id>/artifacts.md`.

## Change Summary

- Change ID: `<change-id>`
- Capability/specs: `<affected capability ids>`
- Status: `draft | approved | implementing | review | verified | archived`
- Owner/requester: `<name or role>`
- Last updated: `<YYYY-MM-DD>`

## Phase Gate Status

| Phase | Specialist skill(s) | Required artifact(s) | Artifact path / evidence | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| 1. Requirements | `product-manager` | PRD, user stories, priority, acceptance criteria | `proposal.md`, `specs/<capability>/spec.md` | `pending` | |
| 2. Architecture | `software-architect` | Context boundaries, ADR notes, OTP/data-flow decisions | `design.md` | `pending` | |
| 3. Planning | `planner` | Four-phase implementation plan, file paths, dependencies | `tasks.md` | `pending` | |
| 4. Data layer | `database-optimizer` | Schema/migration/index/query strategy | `design.md#data-layer` or `data-design.md` | `pending` | |
| 5. Backend | `tdd-workflow`, `backend-patterns` | Tests, context APIs, backend implementation notes | `tasks.md`, test files | `pending` | |
| 6. Frontend / UX | `frontend-developer`, `ux-architect` | LiveView/UI design, component/accessibility notes | `design.md#frontend-ux` or `ux-design.md` | `pending` | |
| 7. Review / Security | `code-review`, `security-review` | Review findings, security checklist, fixes | `review.md`, `security-review.md` | `pending` | |
| 8. Verification | `verification-loop` | Compile/format/credo/test/precommit evidence | `verification.md` | `pending` | |

Status values: `pending`, `in-progress`, `blocked`, `done`, `skipped`.

If a phase is skipped, record the reason in Notes. Do not mark a phase `done` unless its required artifacts exist or the evidence is linked.

## Deliverable Inventory

| Artifact | Purpose | Required? | Location | Status |
| --- | --- | --- | --- | --- |
| `proposal.md` | Why, what changes, impact | Yes for OpenSpec changes | `openspec/changes/<change-id>/proposal.md` | `pending` |
| `tasks.md` | Implementation checklist and task completion | Yes for OpenSpec changes | `openspec/changes/<change-id>/tasks.md` | `pending` |
| `design.md` | Architecture/data/security/UX decisions when needed | Conditional | `openspec/changes/<change-id>/design.md` | `pending` |
| `specs/<capability>/spec.md` | Requirement deltas and scenarios | Yes for behavior changes | `openspec/changes/<change-id>/specs/<capability>/spec.md` | `pending` |
| `review.md` | Code review findings and resolution | Yes after implementation | `openspec/changes/<change-id>/review.md` | `pending` |
| `security-review.md` | Security findings and resolution | Yes for user/data/auth/external-input changes | `openspec/changes/<change-id>/security-review.md` | `pending` |
| `verification.md` | Verification commands and results | Yes before handoff | `openspec/changes/<change-id>/verification.md` | `pending` |

## Verification Evidence

Record final validation evidence here or link to `verification.md`.

```text
$ openspec validate <change-id> --strict
<result>

$ mix precommit
<result>
```

## Open Questions / Blockers

- [ ] `<question or blocker>`
