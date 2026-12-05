# listenly-legal

The public static site at listenly.integrationworks.org: Listenly's privacy policy, terms, delete-account and confirmed pages (English and Spanish) and the app-site-association file. The shipped app links to these pages.

Read first: the jon-environment skill (how Jon's projects, tickets and tools work). This file holds only this repo's own rules.

## Tests
Run `sh scripts/test.sh`. It prints one PASS or FAIL line per check, ends with a `TESTS:` summary line and exits 0 only when every check passes.

## Rules for this repo
- Change no legal wording unless a ticket says so; the wording is Jon's. Keep the page URLs the app links to loading after every merge.
- The repo is public: never commit a secret or personal data.

## Commits and pull requests
- Every commit is authored as Jon Buford <268253871+jebontheside@users.noreply.github.com>.
- No AI attribution in a commit message or PR body: no Co-Authored-By trailer, no session link, no "Generated with" line. The `commit-message` check fails it. Never amend or force-push to fix it; open a clean branch.
- Branch names start `claude/` or `jebuford/`. The merge queue ignores other branches.
- One change per pull request; change only the files the ticket names. Land through the pull request and the Mergify queue. Never merge or approve yourself.

## Checks
This public repo runs its own checks (`.github/workflows/checks.yml`: gitleaks, commit-message, denylist; plus `tests`). It does not use the shared gate: no `protected-paths` signature check and no cross-model `review` (Jon, 12/5). Edits under `.github/` and `.mergify.yml` still deserve Jon's eyes in the pull request.

Push once when the change is complete. After that, push once more for each review round, up to two rounds, without asking: the gate expects those pushes. A push for a round past two is Jon's call, so ask him first. Never amend or force-push.
