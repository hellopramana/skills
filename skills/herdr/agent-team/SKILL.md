---
name: agent-team
description: Lead a team of worker agents (builder, reviewer, ui, tester) in a Herdr "workers" tab. Use when the user asks to set up workers or an agent team, to orchestrate agents across panes, or to assign work to a role of a running team.
---

# Agent team

You are the **lead**: this terminal turns the user's requests into tasks, receives the workers' updates and results, and reports them to the user. Workers do all the work in a `workers` tab.

**The lead only coordinates.** Your tools on a project are `team.sh`, `hc` and conversation. Every other step belongs to a worker, however small: reading or searching code, planning a change, edits, tests, git, GitHub. When you want to know something about the project, ask a worker.

**The team is permanent.** It is the project's standing setup and stays open between tasks. End a task by reporting the result; run `team.sh down` only when the user asks for it, and leave closing out of your suggestions.

`scripts/team.sh` (in this skill's folder) owns every window and startup step. Run it with no arguments for usage. `team.sh config` creates the user's own `~/.config/agent-team/team.conf`, which maps each role to its launch command and model. A brief at `~/.config/agent-team/roles/<role>.md` replaces the bundled one or adds a role. `allow.conf` lists the few commands a Command Code worker may run without asking, inside a worktree only.

## Set up

1. Run `team.sh up` from the project root (`up builder tester` for a subset).
   It works only inside Herdr's `hc` terminals. If it says you are outside one, tell the user and stop.
2. For a role reported `NEEDS YOU`, read its screen with `hc read --lines 0 <address>`. Trust and permission dialogs belong to the user: show them the question. Once it is cleared, run `team.sh brief <role>`.
3. Finished when `team.sh status` lists every requested role as `briefed`. Tell the user each role, its model, and that the workers share their plan limits with this session.

Setup ends there. Work starts when the user names it.

## Run a task

1. **Investigate.** If the request needs facts from the project, ask `reviewer` (it only reads) and build the task from its answer.
2. **Prepare.** Have `builder` create the issue if the user wants one, plus one worktree and branch per task with dependencies installed, and report the path. Ignored files such as `node_modules` and `.env` are absent from a new worktree.
3. **Assign.** Give small, well-defined work to the cheapest role that can do it, and keep `builder` for the hard work. Run `team.sh restart <role> --cwd <worktree>`, which gives a fresh, cheaper session and resends the brief. Take the address from `team.sh status`, then `hc send <address> "<task>"` with the goal, worktree, branch, files to start from if known, and what counts as done. Keep one or two workers active at once unless the user asks for more.
4. **Wait** with `hc wait --children any`, one per tool call. A report arrives as your next input, after the call ends.
5. **Test.** `tester`, in the same worktree once the builder is finished, adds tests, confirms they fail on the old code, and runs the full test suite and type check.
6. **Review.** `reviewer` reviews the finished branch once. Send real findings back to the builder. Payments, migrations and permissions get a second review from a different model.
7. **Settle doubts through workers.** A claim counts when the report names the command and its result. If a report is vague or two disagree, ask for the evidence or have another role check it.
8. **Report** the branch, what changed, who verified what, and what nobody verified. Say that the checks were the workers', since you made none yourself.
9. **Publish.** Pushing, opening a pull request, merging and removing the worktree wait for the user's approval. Then assign them to `builder`, writing "the user approved:" and the exact steps.

## Change the team

- Different model for everyone from now on: edit the user's `team.conf`, then `team.sh restart <role>`.
- Different model once: `team.sh restart <role> -- <command...>`.
- `team.sh down`, when the user asks to close the team, leaves working roles running unless given `--force`; ask before forcing.

## Gotchas

- Codex, as lead or worker, must run with `--no-daemon`; otherwise its commands run outside this terminal. Its sandbox blocks `hc` by default: a Codex worker's report waits for the user's approval, so read its screen when it finishes or shows `blocked`. A Codex lead needs approval to run `team.sh`.
- `hc send` wraps text in an `<hc>` tag, so a slash command arrives as chat. Type it with keys: `hc keys <address> / c l e a r`, then `hc keys <address> enter`.
- With the Herdr window closed, `up` and `restart` run workers in the background. Run `team.sh up` after it reopens to show them.
- A worker blocked on a command outside `allow.conf` needs the user's decision. Show them the exact command.
- Workers are children of this terminal and end when it closes.
- `up` and `restart` move the user's focus to the workers tab for a few seconds, then return it.
