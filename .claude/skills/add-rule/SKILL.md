---
name: add-rule
description: Turn a recurring review comment into a rule the agents follow from now on — a mechanical check when a script can decide it, otherwise one line in a path-scoped rule file. Proposes first, applies after approval.
disable-model-invocation: true
argument-hint: "<rule in plain English> [bad example or PR comment link]"
---

# Add rule

1. Take the rule in plain English and, if given, a bad example or the PR comment that prompted it.
2. Check it isn't already covered: `grep` `.claude/rules/` and `AGENTS.md`.
3. Decide where it goes:
   - **A script can decide it from the diff and every match is wrong** → propose a Semgrep rule or an
     architecture test for the product repo. That is a proposal only; it lands through a normal PR there.
   - **Otherwise** → one imperative line in the matching `.claude/rules/*.md`. No file covers those paths →
     create one with `paths:` frontmatter. Never add it to `AGENTS.md`; that file is loaded every turn.
4. Show the diff and the paths it applies to. **Wait for approval**, then apply it.
