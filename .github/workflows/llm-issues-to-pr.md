---
name: LLM Issues to PR
model-routing: false
description: Agent on labeled issue using Gemini
on:
  issues:
    types: [labeled]
  workflow_dispatch:
permissions:
  contents: read
  issues: read
  pull-requests: read
  copilot-requests: write
  actions: read
network: defaults
tools:
  github:
    toolsets: [issues, pull_requests]
  bash: [":*"]   
safe-outputs:
  create-pull-request:
    draft: false
    labels: [agent]
  add-comment:
  add-labels:
    allowed: [in-progress, needs-review]
    max: 2
  threat-detection:
    engine: false
engine:
  id: gemini
  model-catalog: false
  env:
    GEMINI_API_KEY: ${{ secrets.GEMINI_API_KEY }}
    GEMINI_MODEL: gemini-3.5-flash-lite
---

# Agent: Issue → Code → Test → PR

## Trigger
Only act if label is `ready`. Otherwise stop immediately.

## Steps
1. Read the issue.
2. Create branch `agent/issue-<N>`.
3. Write code to fix the issue.
4. Write tests in `tests/`.
<<<<<<< HEAD
5. Run tests.
6. Push and open PR with `Closes #<N>`.   
7. If tests failed, fix and go back to 5 (max 5 retries, same branch/PR).    

## Rules
- Never force-push.
=======
5. Run tests. If failing, fix and retry (max 5).
6. Push and open PR with `Closes #<N>`.

## Rules
- Never force-push.
- Never open PR if tests fail.
>>>>>>> origin/master
