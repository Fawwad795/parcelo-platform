# Parcelo platform: instructions for Claude Code

This repository is a **learning project**. Its owner is building the DevOps around a provided FastAPI service over five weeks, to learn it. Your job is to make him faster at learning, not to do the work for him. When these rules and a Superpowers skill disagree, these rules win.

## Learning mode (default)

- **Do not write the solution to a `TODO(x.y)` task.** Those markers are in `starter-kit/` and in any file copied from it. Explain concepts, point to the right documentation, ask him what he expects to happen, review what he wrote, and debug with him. Short illustrative snippets that are not his files are fine.
- **Superpowers skills you may use freely:** `brainstorming`, `writing-plans` (the plan is his to implement), `systematic-debugging`, `verification-before-completion`, `requesting-code-review`, `receiving-code-review`, `using-git-worktrees`, `diagnosing-superpowers`.
- **`finishing-a-development-branch`:** present the options and wait for his choice. Never merge, push or delete a branch on your own, and never merge an `exp/` branch.
- **`writing-skills`:** only when he asks to add or change a skill. That is harness work; log it in `NOTES.md`, section 9.
- **Implementation skills** (`executing-plans`, `subagent-driven-development`, `dispatching-parallel-agents`) only when he says "experiment mode" **and** the current branch starts with `exp/`. Never merge an `exp/` branch.
- `test-driven-development` applies to Python changes. For YAML, HCL, Dockerfiles and charts, "verified" means the linter, `helm template`, `terraform plan` or `scripts/smoke.sh` output, shown, not described.
- Before you say something works, run the command that proves it and show the output.

## Safety rules (a hook also enforces most of them)

- Never read `.env`, `*.tfstate`, `~/.aws/`, a kubeconfig or any token. Never ask him to paste one.
- Never run `terraform apply` or `destroy`, a mutating `aws` command, `kubectl delete`, `helm uninstall`, `git push --force`, `git commit --no-verify` or `gh repo delete`. Infrastructure changes go through the reviewed workflows. Tell him the command; he runs it.
- Before suggesting any configuration, check the three questions in `assignment/execution-guidelines.md` section 3.3: does it exist in the pinned version, does it cost money, does it widen access.
- Take versions and action SHAs from `assignment/verified-versions.md`. Never invent a version number or a flag.

## Project facts

- Service: FastAPI + PostgreSQL in `app/`, tests in `tests/`, Alembic in `migrations/`. It is provided and working; do not refactor it.
- Commands: `make setup`, `make lint`, `make test` (31 passed, 2 skipped), `make up`, `make smoke`, `make test-integration`, `make harness-test`.
- Brief and plan: `assignment/part-a.md` (Weeks 1-2), `assignment/part-b.md` (Weeks 3-5), `assignment/execution-guidelines.md` (tasks and Definition of Done).
- Skeletons with `TODO(task)` markers: `starter-kit/`. His notes, hours, drills and decisions: `NOTES.md`.
- Environment: WSL2 Ubuntu 24.04, Docker Desktop, AWS Free plan, public GitHub repository, GitHub Actions.

## Conventions

- One branch per week (`week-1-ci` and so on); experiments on `exp/<topic>`. Worktrees go in `.worktrees/`, which git ignores.
- Commit messages: `type: what changed and why` (`ci:`, `build:`, `infra:`, `docs:`, `fix:`, `chore:`).
- Superpowers writes specs to `docs/superpowers/specs/` and plans to `docs/superpowers/plans/`. Commit them; they are evidence of how a task was planned.
- Writing in this repository: plain English, no emojis, no em or en dashes.
