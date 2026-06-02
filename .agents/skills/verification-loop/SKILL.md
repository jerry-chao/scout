---
name: verification-loop
description: Comprehensive verification system for Elixir/Phoenix projects. Runs build, type checks, tests, formatting, and security scans in sequence. Use after completing features or before PRs.
---

# Verification Loop for Elixir/Phoenix

A comprehensive verification system to ensure code quality before merging.

## When to Activate

- After completing a feature or significant code change
- Before creating a PR
- After refactoring
- When you want to ensure all quality gates pass

## Verification Phases

### Phase 1: Compilation
```bash
mix compile --warnings-as-errors 2>&1 | tail -20
```
If compilation fails, STOP and fix before continuing.

### Phase 2: Code Formatting
```bash
mix format --check-formatted 2>&1 | head -20
```
If unformatted files found, run `mix format` first.

### Phase 3: Static Analysis (Credo)
```bash
mix credo --strict 2>&1 | tail -30
```
Report all issues. Fix critical ones before continuing.

### Phase 4: Test Suite
```bash
mix test 2>&1 | tail -30
```
Report:
- Total tests
- Passed / Failed / Excluded
- Failures details if any

### Phase 5: Precommit Check
```bash
mix precommit 2>&1 | tail -50
```
This runs the project's combined quality gate.

### Phase 6: Security Scan
```bash
# Check for hardcoded secrets
grep -rn "password\|secret\|api_key\|token" --include="*.ex" --include="*.exs" lib/ config/ 2>/dev/null | grep -v "test\|_test\|fixture\|factory" | head -10

# Check dependencies
mix deps.audit 2>&1 | head -10
mix hex.audit 2>&1 | head -10
```

### Phase 7: Diff Review
```bash
git diff --stat
git diff HEAD --name-only
```

Review each changed file for:
- Unintended changes
- Missing error handling
- Potential edge cases
- Missing tests

## Output Format

After running all phases, produce a verification report:

```
VERIFICATION REPORT
==================

Compile:     [PASS/FAIL]
Format:      [PASS/FAIL]
Credo:       [PASS/FAIL] (X issues)
Tests:       [PASS/FAIL] (X/Y passed)
Precommit:   [PASS/FAIL]
Security:    [PASS/FAIL] (X issues)
Diff:        [X files changed]

Overall:     [READY/NOT READY] for PR

Issues to Fix:
1. ...
2. ...
```

## Quick Verification

For rapid checks during development:

```bash
# Quick compile + test
mix compile --warnings-as-errors && mix test

# Full precommit
mix precommit
```

**Remember**: Run `mix precommit` before every push. It's the project's quality gate.
