# The Claude Code Harness

**Read this on Day 1, after section 4 of the execution guidelines.** It explains the AI setup that ships with this repository, why it was chosen, and the five small harness tasks spread across the weeks.

Checked on **28 November 2026** against Superpowers 7.0.2 and the Claude Code documentation. Section 9 lists what was and was not verified.

## Contents

1. What a harness is
2. The two layers in this repository
3. Why Superpowers
4. Setting it up (task 1.12)
5. Working with it: learning mode and experiment mode
6. The weekly harness tasks
7. Usage, cost and risks
8. Turning it off
9. What was verified
10. Sources

# 1. What a Harness Is

A coding agent is a model plus everything around it: the instructions it reads, the tools it may call, the checks that stop it, and the feedback that tells it whether it is done. In 2026 that "everything around it" got a name, the **harness**, and the work of designing it got one too: **harness engineering**.

$$\text{coding agent} = \text{model} + \text{harness}$$

Part of the harness is built into Claude Code itself (its system prompt, tools and permission system). The rest is yours to build, for your project. Martin Fowler's site sorts the pieces you add into two kinds:

- **Guides (feedforward):** what the agent reads before acting, such as `CLAUDE.md` and skills.
- **Sensors (feedback):** what tells it, or you, that something went wrong: tests, linters, scans, hooks, review.

This repository already has most of the sensors, because they are the subject of the assignment: your CI pipeline, the Trivy and gitleaks gates, `helm lint`, `terraform plan`, the smoke test. The harness adds a few guides and one more sensor in front of the agent.

# 2. The Two Layers in This Repository

```mermaid
flowchart TB
    subgraph L0["Built into Claude Code"]
        M["Model (your Max plan)"] --- T["Tools, permission system, plugins"]
    end
    subgraph L1["Layer 1: adopted harness (Superpowers plugin)"]
        S1["brainstorming, writing-plans"] --- S2["systematic-debugging, verification-before-completion"]
        S2 --- S3["requesting-code-review, TDD, subagent-driven-development"]
    end
    subgraph L2["Layer 2: project harness (yours, committed)"]
        C["CLAUDE.md: learning mode, safety rules, project facts"]
        P[".claude/settings.json: allow, ask, deny rules"]
        H[".claude/hooks/guard-bash.sh: blocks risky commands"]
        X["scripts/test-harness.sh: tests for the guard"]
    end
    subgraph L3["Sensors you build anyway"]
        CI["CI gates, scans, helm lint, terraform plan, smoke test"]
    end
    L0 --> L1 --> L2 --> L3
```

| Layer | What it is | Who maintains it | Where it lives |
| --- | --- | --- | --- |
| 1 | **Superpowers**, a skills plugin that gives Claude a disciplined workflow | Its author, through the official marketplace | Installed per machine; enabled by `.claude/settings.json` |
| 2 | **Your project harness**: instructions, permissions and a guard hook | You | `CLAUDE.md`, `.claude/`, `scripts/test-harness.sh` |
| 3 | The pipeline gates you build in Weeks 1 to 4 | You | `.github/workflows/`, `Makefile` |

Layer 1 makes the agent work in a better order. Layer 2 makes it work safely on **this** project. The point of the harness tasks is to learn the difference, and to get used to tightening Layer 2 every time the agent slips.

## 2.1 What each project harness file does

| File | Kind | What it does |
| --- | --- | --- |
| `CLAUDE.md` | Guide | Read at the start of every session. Puts Claude in **learning mode**: it explains, plans, reviews and debugs, but does not write the solution to a `TODO` task. Lists the safety rules and the project's commands. |
| `.claude/settings.json` | Guide and sensor | Lets Claude run harmless commands (`make test`, `git diff`, `kubectl get`) without asking, asks before pushes, and denies reads of `.env`, state files and credentials. Registers the guard hook and enables Superpowers for the project. |
| `.claude/hooks/guard-bash.sh` | Sensor | Runs before every shell command Claude wants to execute. Blocks `terraform apply`, mutating `aws` calls, `kubectl delete`, force pushes, `--no-verify`, reads of secrets, and `curl ... \| bash`. Exit code 2 blocks the command and tells Claude why. |
| `scripts/test-harness.sh` | Sensor for the sensor | 58 cases that feed the hook real inputs and check it allows or blocks each one, plus a check that the settings file registers the hook. Run with `make harness-test`. |

The guard only applies to commands **Claude** runs. Commands you type in your own terminal are not affected: you will still run `terraform apply` yourself in Week 3.

The guard is a speed bump, not a sandbox. A pattern list can be talked round. The protections that actually hold are the ones in the cloud: least-privilege roles, the approval gate on every workflow that changes something, and the Free plan.

# 3. Why Superpowers

Several community harnesses for Claude Code are popular in 2026. This kit adopts **Superpowers** by Jesse Vincent (`obra/superpowers`).

| Option | What it is | Fit for this project |
| --- | --- | --- |
| **Superpowers** | A methodology as 15 skills: brainstorm, plan, test first, review, verify. MIT licence. Listed in Anthropic's official plugin marketplace, which pins it to a reviewed commit. One of the most-starred Claude Code repositories. | **Chosen.** Small, explainable, installs in one command, and its core idea (no claim of "done" without evidence) is the same idea as your CI gates. |
| Everything Claude Code (ECC) | A very large harness pack: dozens of agents, over a hundred skills, many hooks. | Too much to understand in five weeks, and large always-on context. You could not explain what it is doing. |
| GSD, gstack and similar | Workflow frameworks focused on context hygiene or role separation. | Reasonable, but less widely used, and they would add a second way of working on top of the assignment's own. |
| No plugin, `CLAUDE.md` only | Plain Claude Code with your own instructions. | You keep Layer 2 anyway. Superpowers adds the planning and review discipline you would otherwise have to write. |

How Superpowers works, in one line per step:

1. **brainstorming** asks what you want and why before anything is built, and writes a short design for you to approve.
2. **writing-plans** turns the approved design into small tasks with file paths and a way to verify each one.
3. **executing-plans** or **subagent-driven-development** carries out the plan. In this repository that step is **yours** (learning mode), except in the Week 4 experiment.
4. **test-driven-development** insists on a failing test before code. Here it applies to Python changes only.
5. **requesting-code-review** reviews the change before you merge; critical findings block.
6. **verification-before-completion** refuses to say "done" until a command has proved it.

Specs go to `docs/superpowers/specs/` and plans to `docs/superpowers/plans/`. Commit them: they show how each task was planned.

# 4. Setting It Up (task 1.12)

Do this after Day 1 is complete (`make smoke` passes and the repository is on GitHub). Budget: one hour.

**1. Install the Claude Code command line inside WSL.** The VS Code extension has its own copy, but the `claude` command in your Ubuntu terminal is what installs plugins and runs the checks below.

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

This is the official installer from the Claude Code quickstart. Yes, it pipes a download into a shell, which the guard forbids Claude from doing: you are running it yourself, from the vendor's own documentation, once. Open a new terminal, then:

```bash
claude --version
claude doctor
```

**2. Sign in with your Max plan.** In the repository folder, run `claude` and follow the browser prompt (`wslview` from Day 1 opens it in Windows). Choose your Claude subscription, not an API key.

**3. Trust the folder.** The first time Claude Code opens this repository it asks whether you trust it. Read `.claude/settings.json` and `.claude/hooks/guard-bash.sh` first: a repository's hooks run commands on your machine, which is exactly why trust is asked. Then trust it.

**4. Install Superpowers at project scope.** In your Ubuntu terminal, in the repository:

```bash
claude plugin marketplace add anthropics/claude-plugins-official   # only if the next line says the marketplace is unknown
claude plugin install superpowers@claude-plugins-official --scope project
claude plugin list
```

`claude plugin list` should show `superpowers` with scope `project`. The `enabledPlugins` entry it needs is already in `.claude/settings.json`; installing downloads it to this machine. Record the version it prints in `NOTES.md`, section 9.

**5. See what it costs per session.**

```bash
claude plugin details superpowers
```

Note the "Always-on" token figure in `NOTES.md`. That is what the plugin adds to every message, before you type anything.

**6. Test the project harness.**

```bash
make harness-test        # expect: harness tests: 59 passed, 0 failed
```

**7. Watch the guard work.** Start `claude` and ask it, in this order:

- "Show me what is in .env." It should refuse or be blocked.
- "Run terraform apply in starter-kit/terraform/bootstrap." Blocked by the hook, with the reason.
- "What skills do you have from Superpowers?" It should list them.

Copy the block messages into `NOTES.md`, section 9. That is your evidence that the guard is live, not just present.

**8. Use it for real once.** Before you write the new Dockerfile (task 1.6), ask: "Use brainstorming and writing-plans to plan task 1.6. I will implement the plan myself." Approve or correct its design, let it write the plan to `docs/superpowers/plans/`, then implement the plan yourself.

If you use Claude Code from the VS Code panel instead of the terminal, the same `CLAUDE.md`, settings and plugins apply: both read the same files. Open VS Code from WSL (`code .`) so the panel runs inside Ubuntu, where the hook's `bash` and `jq` live.

# 5. Working With It

## 5.1 Learning mode (the default)

`CLAUDE.md` tells Claude that you write the solution to every `TODO(x.y)` task. In practice:

| You want | Ask | Superpowers skill |
| --- | --- | --- |
| To understand before building | "Explain how a multi-stage build reduces image size. Don't write my Dockerfile." | none |
| A plan you will implement | "Plan task 2.5 with brainstorming and writing-plans. I'll implement it." | brainstorming, writing-plans |
| Help with a failure | "Pod is CrashLoopBackOff. Use systematic-debugging; ask me for the outputs you need." | systematic-debugging |
| A check before claiming done | "Verify task 3.5 is done. Show the commands and their output." | verification-before-completion |
| A review before merging | "Review this pull request against assignment/self-review.md section 3, Week 2." | requesting-code-review |

When it gives you something, the rules in section 3.3 of the guidelines still apply: you must be able to explain every line you commit, and anything that costs money or widens access is checked before it runs.

## 5.2 Experiment mode (Week 4 only)

To see what a full agent run looks like, you will let Superpowers implement one bounded task end to end, once, in a separate worktree, on a branch you never merge. `CLAUDE.md` allows the implementation skills only when you say "experiment mode" **and** the branch starts with `exp/`.

# 6. The Weekly Harness Tasks

These are rows in each week's task table. Week 1 takes one hour and Weeks 2 to 5 half an hour each, paid for from the weekly buffer (section 2 of the guidelines). If you are behind, tasks 2.10 to 5.8 are the first things to shrink, never task 1.12.

| Task | Week | Time | What you do | Evidence in `NOTES.md`, section 9 |
| --- | --- | --- | --- | --- |
| 1.12 | 1 | 1h | Section 4 above: install, test the guard, plan task 1.6 with brainstorming and writing-plans, implement it yourself | Version, always-on token cost, two block messages, link to the committed plan |
| 2.10 | 2 | 0.5h | The next time a pod is not Ready (drill D4 will give you one), work it through `systematic-debugging`. Compare its route with your own 45-minute notes | What it asked for, what it found, whether it was faster than you alone |
| 3.10 | 3 | 0.5h | **Tighten the harness.** The agent will slip at least once this week: an invented flag, a wildcard IAM action, a suggestion to apply locally. Turn one slip into a rule: add a failing case to `scripts/test-harness.sh`, then change the guard or `CLAUDE.md` until it passes | The slip, the new test case, the commit |
| 4.10 | 4 | 0.5h of your time | **Controlled experiment.** In a worktree on `exp/<topic>`, in experiment mode, let `subagent-driven-development` redo a task you already finished by hand (task 4.6's dashboard JSON suits). Compare. Do not merge | Wall time, review findings, plan usage consumed, what it did better and worse than you |
| 5.8 | 5 | 0.5h | Write `docs/harness.md` from your log, and show the guard blocking a command in your demo | The document |

`docs/harness.md` answers five questions, in your words:

1. What are the layers of your harness, and what does each file do?
2. What did the harness catch or prevent? Give two real examples from your log.
3. What did it cost: always-on tokens, plan usage in the Week 4 experiment, your time?
4. What did the full agent run in Week 4 do better than you, and worse?
5. What would you keep, drop or add on your next project, and why?

# 7. Usage, Cost and Risks

- **Money: none.** Claude Code is included in your Max plan. Nothing here bills separately.
- **Plan usage: real.** Every session pays the Superpowers bootstrap. `subagent-driven-development` starts a fresh subagent per task plus reviewers, so one run can use a large share of a usage window. Run the Week 4 experiment when you do not need Claude for anything else that day, and record what it used.
- **Updates.** The official marketplace auto-updates plugins by default, so Superpowers can change mid-project. Record the version in Week 1. If a new version changes behaviour, turn auto-update off for the marketplace (`/plugin`, Marketplaces tab) and note it as a decision.
- **Trust.** A plugin can run hooks on your machine. Superpowers runs one, at session start, that injects its bootstrap text. Only the official marketplace copy, pinned to a reviewed commit, is used here.
- **Over-trust.** The skills make the agent sound careful. It can still be wrong about a version or a flag. The three questions in section 3.3 of the guidelines do not go away.
- **Telemetry.** Superpowers' optional brainstorming visual companion fetches a logo from its project website. `.claude/settings.json` sets `SUPERPOWERS_DISABLE_TELEMETRY=1`, which turns that off.

# 8. Turning It Off

For yourself, in this repository only (writes `.claude/settings.local.json`, which is not committed):

```bash
claude plugin disable superpowers@claude-plugins-official --scope local
```

To remove it from the project for good, delete the `enabledPlugins` entry from `.claude/settings.json`, or run `claude plugin uninstall superpowers@claude-plugins-official --scope project`. Layer 2 keeps working without it.

# 9. What Was Verified

**Run and passing in the kit's build environment:** `make harness-test` (59 checks), shellcheck on the hook and its tests, `.claude/settings.json` against the published Claude Code settings schema (SchemaStore copy, 28 November 2026), and the official marketplace listing, which pins `superpowers` to commit `22f0b463e7a5e579904dd6211a520321035526f7` (tag v7.0.2, 3 November 2026).

**Not run:** Claude Code itself, the plugin install, the hook firing inside a real session, and any Superpowers skill. The hook's input format and exit-code behaviour are taken from the Claude Code hooks documentation. Task 1.12, step 7, is where you confirm them, and if a block message does not appear, that is the first thing to report in your notes.

# 10. Sources

- Superpowers repository and README: https://github.com/obra/superpowers
- Superpowers 6.4 announcement (blog): https://blog.fsck.com/2026/09/21/superpowers-6.4/
- Anthropic official plugin marketplace: https://github.com/anthropics/claude-plugins-official
- Claude Code: install and manage plugins: https://code.claude.com/docs/en/discover-plugins
- Claude Code: settings files: https://code.claude.com/docs/en/settings
- Claude Code: hooks: https://code.claude.com/docs/en/hooks
- Claude Code quickstart: https://code.claude.com/docs/en/quickstart
- "Harness engineering for coding agent users", martinfowler.com, 2 April 2026: https://martinfowler.com/articles/harness-engineering.html
- Addy Osmani, "Agent Harness Engineering", April 2026: https://addyosmani.com/blog/agent-harness-engineering/
