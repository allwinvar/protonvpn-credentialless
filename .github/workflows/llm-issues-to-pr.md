
---
name: LLM Issues to PR
max-daily-ai-credits: -1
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
pre-agent-steps:
  - name: Create Gemini policy
    run: |
      mkdir -p ~/.gemini/policies
      echo '[[rule]]' >> ~/.gemini/policies/shell.toml
      echo 'toolName = "run_shell_command"' >> ~/.gemini/policies/shell.toml
      echo 'commandPrefix = ["export"]' >> ~/.gemini/policies/shell.toml
      echo 'decision = "allow"' >> ~/.gemini/policies/shell.toml
      echo 'priority = 950' >> ~/.gemini/policies/shell.toml
  - name: Start LiteLLM proxy
    run: |
      pip install litellm
      cat > /tmp/litellm_config.yaml << 'LITEOF'
      model_list:
        - model_name: free
          litellm_params:
            model: google/gemma-4
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: google/gemini-3.5-flash-lite
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: google/gemini-3.8-flash
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: google/gemini-3.6-flash
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: google/gemini-3-flash
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: google/gemini-2.5-flash-lite
            api_key: os.environ/GEMINI_API_KEY
        - model_name: free
          litellm_params:
            model: groq/llama-3.3-70b
            api_key: os.environ/GROQ_API_KEY
      router_settings:
        routing_strategy: simple-shuffle
        num_retries: 3
        fallbacks:
          - free: ["free"]
      LITEOF
      litellm --config /tmp/litellm_config.yaml --port 4000 &
      sleep 5
    env:
      GEMINI_API_KEY: ${{ secrets.GEMINI_API_KEY }}
      GROQ_API_KEY: ${{ secrets.GROQ_API_KEY }}
---
# Agent: Issue → Code → Test → PR

## Trigger
Only act if label is `ready` AND the issue is open. Otherwise stop immediately.   

## Steps
1. Read the issue.
2. Create branch `agent/issue-<N>`.
3. Write code to fix the issue.
4. Write tests in `tests/`.
5. Run tests.
6. Push and open PR with `Closes #<N>`.
7. If tests failed, fix and go back to 5 (max 5 retries, same branch/PR).

## Rules
- Never force-push.   
