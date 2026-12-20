
### 2026-12-20 - Week 0 complete
- Goal: tools, repo, bootstrap stack, CI.
- What I did: installed tools, pushed scaffold, ran make bootstrap (state bucket, budget, GitHub OIDC role).
- What broke: tflint install script URL returned 404 (used release zip); git push rejected because GitHub repo already had a commit (used force-with-lease); Checkov flagged 4 state bucket findings (skipped with reasons, ADR 0003).
- Decisions: ADR 0001 (eu-central-1), 0002 (local bootstrap state), 0003 (state bucket trade-offs).
- Teardown: nothing to tear down, no compute created.
