---
name: new-feature-workflow
description: Orchestrates the required end-to-end workflow for new Phoenix feature development in this project, from PRD and OpenSpec proposal through architecture, planning, database design, TDD implementation, frontend/UX, review, security, and verification. Use whenever creating or substantially changing a feature/capability.
---

# New Feature Workflow

Use this skill whenever the user asks to create, implement, design, plan, or substantially change a feature/capability in this Phoenix project.

This is the project-level coordinator skill. It does not replace the specialist skills; it tells the agent when to load and apply them so every new feature follows the same delivery standard.

## Core Rule

For every new feature, follow the phases below in order. At the beginning of each phase, load the listed specialist skill(s) with the `skill` tool and apply their instructions before producing deliverables or editing code.

If the user's request is explicitly limited to a smaller slice, keep the work scoped, but still preserve the relevant gates: requirements clarity, architecture fit, tests, review, security, and verification.

## Mandatory OpenSpec Gate

Before implementation for any new capability, breaking change, architecture shift, or significant security/performance change:

1. Read `station/openspec/AGENTS.md` and follow OpenSpec workflow.
2. Inspect current context:
   - `openspec list`
   - `openspec list --specs`
   - relevant files under `station/openspec/specs/`
3. Create or update an OpenSpec change when required:
   - `openspec/changes/<change-id>/proposal.md`
   - `openspec/changes/<change-id>/tasks.md`
   - `openspec/changes/<change-id>/design.md` when architecture, security, performance, data model, or cross-cutting complexity warrants it
   - spec deltas under `openspec/changes/<change-id>/specs/<capability>/spec.md`
4. Validate with:
   - `openspec validate <change-id> --strict`
5. Do not start implementation until the proposal is approved, unless the user explicitly asks only to draft the proposal/spec.

Skip OpenSpec only for bug fixes that restore intended behavior, typo/format/comment changes, non-breaking dependency/config changes, or tests for existing behavior.

## OpenSpec Artifact Management

Yes: use the OpenSpec change directory as the single source of truth for both the OpenSpec pre-implementation gate and the statistics/management of all 8 phase outputs.

For every OpenSpec-managed feature, create and maintain this structure:

```text
openspec/changes/<change-id>/
├── proposal.md              # Phase 1: requirements summary, why/what/impact
├── tasks.md                 # Phase 3: implementation checklist and completion status
├── design.md                # Phases 2/4/6: architecture, data, UX decisions when needed
├── artifacts.md             # 8-phase artifact ledger and gate status
├── review.md                # Phase 7: code review findings and resolution
├── security-review.md       # Phase 7: security review findings and resolution
├── verification.md          # Phase 8: verification command evidence
└── specs/<capability>/spec.md
                              # Phase 1 acceptance requirements/scenarios
```

Use `templates/phase-artifacts.md` from this skill as the starting template for `openspec/changes/<change-id>/artifacts.md`.

Artifact tracking rules:

- `proposal.md`, `tasks.md`, and `specs/<capability>/spec.md` remain the OpenSpec-required core artifacts.
- `design.md` is required when the feature has architecture, data model, security, performance, integration, or UX decisions that need durable documentation.
- `artifacts.md` is the phase ledger. Keep one row per phase with status: `pending`, `in-progress`, `blocked`, `done`, or `skipped`.
- `review.md`, `security-review.md`, and `verification.md` capture final quality gates and evidence.
- Do not mark a phase `done` in `artifacts.md` until its required artifact exists or the evidence is linked.
- Keep `tasks.md` as the executable implementation checklist. Keep `artifacts.md` as the management/statistics dashboard.
- Run `openspec validate <change-id> --strict` after updating required OpenSpec files. Extra management files such as `artifacts.md`, `review.md`, `security-review.md`, and `verification.md` support governance but do not replace valid OpenSpec deltas.

Recommended gate model:

| Gate | Required before moving on |
| --- | --- |
| Proposal gate | `proposal.md`, initial `specs/<capability>/spec.md`, initial `artifacts.md`, and `openspec validate <change-id> --strict` pass |
| Implementation gate | Proposal approved, Phase 1–3 rows in `artifacts.md` marked `done`, `tasks.md` ready |
| Review gate | Implementation tasks complete, review/security rows created with findings or explicit N/A |
| Verification gate | `verification.md` records command results, `mix precommit` run when changes are complete |
| Archive gate | Tasks checked off, specs updated/archived according to OpenSpec workflow |

## Phase 1: Requirements / Product Discovery

Load: `product-manager`

Use this phase to clarify what should be built before deciding how to build it.

Required outputs:

- PRD or concise product brief
- User stories / jobs-to-be-done
- Acceptance criteria
- Priority / MVP vs later scope
- Edge cases and non-goals
- Success metrics when useful

Checklist:

- Identify primary user and business goal.
- Separate must-have behavior from nice-to-have behavior.
- Ask 1–2 clarifying questions if requirements are ambiguous and cannot be inferred safely.
- Translate approved requirements into OpenSpec requirements/scenarios when OpenSpec applies.

## Phase 2: Architecture

Load: `software-architect`

Use this phase to decide where the feature belongs and how it should fit the Phoenix/Elixir system.

Required outputs:

- Context/bounded-context placement
- Module and boundary decisions
- OTP process choices, if any
- Data flow and integration points
- ADR-style decision notes for meaningful trade-offs
- Risks and rollback/migration considerations

Checklist:

- Prefer simple context functions over new processes unless OTP is justified.
- Keep domain logic out of controllers/LiveViews.
- Confirm authentication/current_scope implications.
- Identify affected routes, contexts, schemas, workers, external APIs, and UI areas.

## Phase 3: Implementation Planning

Load: `planner`

Use this phase to convert requirements and architecture into an actionable plan.

Required outputs:

- Four-phase implementation plan:
  1. Spec/test scaffolding
  2. Data/domain/backend implementation
  3. UI/API integration
  4. Review, security, and verification
- Exact file paths expected to change
- Dependencies between tasks
- Test strategy and commands
- Risks / sequencing constraints

Checklist:

- Keep task order executable and incremental.
- Include migrations before code that depends on new tables/columns.
- Include tests before implementation when TDD applies.
- Update OpenSpec `tasks.md` with the implementation checklist when using OpenSpec.

## Phase 4: Data Layer

Load: `database-optimizer`

Use this phase for any schema, migration, Ecto query, indexing, or data-access change.

Required outputs:

- Schema and migration design
- Association/preload strategy
- Index and constraint strategy
- Query performance considerations
- Backfill/migration safety notes when needed

Checklist:

- Use Ecto constraints and database constraints together where appropriate.
- Do not cast programmatically controlled fields such as `user_id`; set them explicitly.
- Preload associations accessed by templates.
- Add indexes for lookup, filtering, uniqueness, and foreign keys where appropriate.
- Consider data migration/rollback impact before writing migrations.

## Phase 5: Backend Development

Load: `tdd-workflow` and `backend-patterns`

Use this phase to implement domain behavior, context APIs, background jobs, integrations, and server-side tests.

Required outputs:

- Tests first where feasible
- Context functions with clear public APIs
- Ecto changesets/queries following project conventions
- Controller/LiveView/server-side integration as needed
- Error handling and observability appropriate to the feature

Checklist:

- Follow Red → Green → Refactor.
- Pass `current_scope` as the first argument to context functions for authenticated/user-scoped behavior.
- Use `current_scope.user`, not `current_user` assigns.
- Prefer `Req` for HTTP calls; do not introduce `httpoison`, `tesla`, or `httpc`.
- Use `Task.async_stream/3` for bounded concurrent enumeration when needed.
- Avoid adding dependencies unless clearly justified.

## Phase 6: Frontend / UX

Load: `frontend-developer` and `ux-architect`

Use this phase for LiveView, HEEx, Tailwind, forms, components, interactions, and accessibility.

Required outputs:

- LiveView/component implementation following Phoenix v1.8 rules
- Responsive Tailwind UI with polished states and micro-interactions
- Accessible labels, focus states, and semantic structure
- LiveView tests for key interactions when applicable

Checklist:

- Begin LiveView templates with `<Layouts.app flash={@flash} ...>` and pass `current_scope` when needed.
- Use `<.input>` for form inputs and `to_form/2`-driven forms.
- Give forms/buttons/key regions stable unique DOM IDs for tests.
- Use streams for rendered collections instead of assigning large lists.
- Use `<.link navigate={...}>` / `<.link patch={...}>`; do not use deprecated `live_redirect` or `live_patch`.
- Do not write inline `<script>` tags; use hooks in `assets/js` and import via `app.js`.
- Use Tailwind v4 import syntax in `app.css`; do not use `@apply`.
- Use `<.icon>` for icons; do not introduce Heroicons modules directly.

## Phase 7: Review and Security

Load: `code-review` and `security-review`

Use this phase after implementation and before final validation.

Required outputs:

- Code review findings fixed or explicitly documented
- Security review findings fixed or explicitly documented
- Confirmation that auth, authorization, validation, and data exposure are appropriate

Checklist:

- Check correctness, maintainability, idiomatic Elixir/Phoenix, and test coverage.
- Verify route placement and pipelines:
  - authenticated routes use `[:browser, :require_authenticated_user]`
  - routes that work with or without auth use `:browser`
- Explain which router scope/pipeline a route is placed in and why when adding routes.
- Validate authorization at context boundaries, not just UI visibility.
- Check input validation, file uploads, SQL injection protections, CSRF expectations, secrets, and external API handling.

## Phase 8: Verification

Load: `verification-loop`

Use this phase at the end of the feature or before handing work back.

Required command sequence:

1. Compile
2. Format check / formatting
3. Credo or configured static analysis when available
4. Targeted tests
5. Broader tests when appropriate
6. `mix precommit` as the final project-required check

Checklist:

- Start with targeted tests for changed files, then broaden.
- Run `mix precommit` when all changes are complete.
- Fix issues caused by the feature.
- Do not claim validation passed unless the command was run and passed.
- If a command fails or times out, report the exact command and relevant failure summary.

## Required Final Response for New Features

When finishing a feature task, include:

- What changed, with project-relative file paths
- Which specialist skills/phases were applied
- OpenSpec change ID and validation result, if applicable
- Tests/verification commands run and results
- Any unresolved risks, skipped checks, or follow-up options

## Skill Invocation Matrix

| Phase | Load these skills | Primary purpose |
| --- | --- | --- |
| Requirements | `product-manager` | PRD, user stories, priorities |
| Architecture | `software-architect` | Context boundaries, OTP choices, ADRs |
| Planning | `planner` | Four-phase implementation plan, file paths, dependencies |
| Data layer | `database-optimizer` | Schema, migration, indexes, query strategy |
| Backend development | `tdd-workflow`, `backend-patterns` | TDD loop and Phoenix backend patterns |
| Frontend / UX | `frontend-developer`, `ux-architect` | LiveView components, design system, accessibility |
| Review | `code-review`, `security-review` | Correctness, maintainability, security |
| Verification | `verification-loop` | compile → format → credo → test → precommit |

## Operating Principles

- Be spec-driven for new capabilities.
- Keep implementation minimal but complete.
- Prefer existing project patterns and dependencies.
- Maintain strict Phoenix v1.8, LiveView, Ecto, Tailwind v4, and authentication conventions from `station/AGENTS.md`.
- Never start the Phoenix development server automatically.
- Never commit changes unless the user explicitly asks.
