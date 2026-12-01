---
name: test-on-staging
description: After merge, decide with observed evidence whether changes are safe for production — pipelines green, staging deployed, a few focused smoke checks — and give one verdict per change.
disable-model-invocation: true
argument-hint: "<branch | issue | PR url> [more…]"
model: sonnet
effort: medium
---

# Test on staging — safe to deploy?

1. **Resolve** each input (branch, issue id, PR URL; several allowed) to merged PRs. Not merged → **WAIT**.
2. **Pipelines:** the master build for each merge commit is green (`gh`, Jenkins read-only).
3. **Deployed:** staging runs a revision that contains the merge commit (service version or deployment
   info). Not yet → **WAIT**.
4. **Smoke:** 1–3 checks per change — one happy path, one reject or regression path — derived from the
   plan's Examples or the PR diff. Use the Apaleo MCP, the API, or the browser in your own staging test
   account. Tag created data with `smoke-<id>` and clean it up. This is not an E2E rerun.
5. **Ask first** before anything that reaches other accounts, staging-wide settings or flags, sends
   emails or webhooks, or can't be cleaned up. Never write to production or to a database directly.
6. **Verdict per change:** SAFE TO DEPLOY · QUICK FIX FIRST · REVERT · WAIT, with the evidence for each
   check. Save it to `$ROOT/ai-plans/<branch>/staging-smoke.md`.
