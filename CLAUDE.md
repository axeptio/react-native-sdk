# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with this repository.

## Important
- ALL instructions within this document MUST BE FOLLOWED, these are not optional unless explicitly stated.
- DO NOT edit more code than you have to.
- DO NOT WASTE TOKENS, be succinct and concise.
- ASK FOR CLARIFICATION If you are uncertain of any of thing within the document.
- NEVER skip pre-commit hooks
- Test code coverage MUST be at least 95%. CI reports coverage (`yarn test --coverage`) but does not fail below it (no `coverageThreshold`), so check it yourself.


## Security & compliance

Build every change as if it will be audited against OWASP and against the controls of ISO/IEC 27001 and SOC 2.

- **OWASP Top 10 / ASVS:** validate every input at the boundary, enforce authorization on every read and write, never build shell strings from input, and return errors without stack traces or internal ids.
- **Secrets:** never in code, committed config, logs or test fixtures. Read them from the secret store the repo already uses.
- **Personal data:** collect and log only what the feature needs. No PII, tokens or full payloads in logs.
- **Least privilege:** new roles, IAM policies, API scopes and tokens get the minimum access that works. Widening one needs a reason in the PR.
- **Change management:** do not bypass hooks, failing checks or required reviews on your own; if one blocks you, stop and ask.
- **Audit trail:** a change that writes sensitive data or settings must leave a record of who changed what and when.
- **Dependencies:** keep `yarn.lock` committed and in sync (`yarn install --immutable`), prefer maintained packages, and treat new HIGH/CRITICAL advisories as blockers. If your change needs a dependency bump, put it in its own commit and mention it in the PR; do not upgrade unrelated packages.
- **Keep this file current:** if your change makes a command, path, version or rule in this file wrong, fix the file in the same PR.
- **Repo specifics:** Public npm package: never commit npm tokens (see `check_npm_token.yml`, `publish.yml`), customer project ids or consent strings, and never log consent payloads. The project id in `example-expo/src/App.tsx` and the client id recorded in `.beads/issues.jsonl` are existing demo/sandbox fixtures (not customer data), so leave them as they are; do not add new ones. `.beads/issues.jsonl` is tracked in this public repo, so do not put customer data in issues.

Applies only where the `bd` CLI is installed (`command -v bd`) and this repo has a `.beads/` directory. If either is missing, ignore the beads instructions below and use your own task tracking.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:ca08a54f -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

## Session Completion

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   bd dolt push
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds
<!-- END BEADS INTEGRATION -->
