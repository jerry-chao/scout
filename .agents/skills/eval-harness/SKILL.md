---
name: eval-harness
description: Eval-driven development (EDD) framework for Elixir/Phoenix projects. Define pass/fail criteria before implementation, track success metrics, and ensure agent reliability through structured evaluation.
---

# Eval-Driven Development for Elixir/Phoenix

A formal evaluation framework implementing eval-driven development (EDD) principles.

## When to Activate

- Setting up evaluation criteria for new features
- Defining pass/fail criteria before implementation
- Measuring implementation quality
- Creating regression test suites
- Benchmarking performance changes

## Philosophy

Eval-Driven Development treats evals as "unit tests for AI-assisted development":
- Define expected behavior BEFORE implementation
- Run evals continuously during development
- Track regressions with each change
- Use pass@k metrics for reliability

## Eval Types

### Capability Evals
Test if something works that didn't before:
```markdown
[CAPABILITY EVAL: device-management]
Task: Implement CRUD for devices
Success Criteria:
  - [ ] Can create device with valid attributes
  - [ ] Validates required fields
  - [ ] Scopes to current_scope.user
  - [ ] LiveView renders device list
  - [ ] Can delete device via UI
Expected: All tests pass, mix precommit clean
```

### Regression Evals
Ensure changes don't break existing functionality:
```markdown
[REGRESSION EVAL: auth-flow]
Baseline: Current main branch
Tests:
  - user-registration: PASS/FAIL
  - user-login: PASS/FAIL
  - session-persistence: PASS/FAIL
  - logout-flow: PASS/FAIL
Result: X/Y passed
```

## Grader Types

### 1. Code-Based Grader (Preferred)
```bash
# Check compilation
mix compile --warnings-as-errors && echo "PASS" || echo "FAIL"

# Check tests pass
mix test test/station/devices_test.exs && echo "PASS" || echo "FAIL"

# Check formatting
mix format --check-formatted && echo "PASS" || echo "FAIL"

# Check precommit
mix precommit && echo "PASS" || echo "FAIL"
```

### 2. Structural Grader
```bash
# Check file exists
test -f lib/station/devices.ex && echo "PASS" || echo "FAIL"

# Check function exists
grep -q "def create_device" lib/station/devices.ex && echo "PASS" || echo "FAIL"

# Check route exists
grep -q "live \"/devices\"" lib/station_web/router.ex && echo "PASS" || echo "FAIL"
```

### 3. Human Review
```markdown
[HUMAN REVIEW REQUIRED]
Change: Added new device context with LiveView
Reason: Architecture decision needs validation
Risk Level: MEDIUM
```

## Eval Workflow

### 1. Define (Before Coding)
```markdown
## EVAL: add-device-management

### Capability Evals
1. Device CRUD context with scoping
2. LiveView with streams for listing
3. Form with validation
4. Delete with confirmation

### Regression Evals
1. Existing auth flow still works
2. Router compiles without warnings
3. Other LiveViews unaffected

### Success Metrics
- All tests pass
- mix precommit clean
- No compilation warnings
```

### 2. Implement
Write code to pass the defined evals.

### 3. Evaluate
```bash
# Run capability evals
mix test test/station/devices_test.exs
mix test test/station_web/live/device_live_test.exs

# Run regression evals
mix test

# Check quality
mix precommit
```

### 4. Report
```markdown
EVAL REPORT: add-device-management
===================================

Capability Evals:
  device-crud:     PASS
  liveview-list:   PASS
  form-validation: PASS
  delete-flow:     PASS
  Overall:         4/4 passed

Regression Evals:
  auth-flow:       PASS
  router:          PASS
  other-views:     PASS
  Overall:         3/3 passed

Quality Gates:
  compile:         PASS (0 warnings)
  format:          PASS
  credo:           PASS
  tests:           PASS (42 tests, 0 failures)
  precommit:       PASS

Status: READY FOR REVIEW
```

## Best Practices

1. **Define evals BEFORE coding** — Forces clear success criteria
2. **Run evals frequently** — Catch regressions early
3. **Use mix precommit as final gate** — It's the project's quality standard
4. **Keep evals fast** — Slow evals don't get run
5. **Version evals with code** — They're first-class artifacts
6. **Human review for security** — Never fully automate security checks

**Remember**: Evals turn "I think it works" into "I proved it works."
