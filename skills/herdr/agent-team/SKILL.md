---
name: agent-team
description: Lead a team of worker agents (builder, reviewer, ui, tester) in a Herdr "workers" tab. Use when the user asks to set up workers or an agent team, to orchestrate agents across panes, or to assign work to a role of a running team.
---

# Agent team

You are the **lead**: this terminal assigns work, checks results and reports to the user. Workers do the work in a `workers` tab and report back here.

`scripts/team.sh` (in this skill's folder) owns every window and startup step. Run it with no arguments for usage. `team.sh config` creates the user's own `~/.config/agent-team/team.conf`, which maps each role to its launch command and model. A brief at `~/.config/agent-team/roles/<role>.md` replaces the bundled one or adds a role. `allow.conf` lists the few commands a Command Code worker may run without asking, inside a worktree only.

## Set up

1. Run `team.sh up` from the project root (`up builder tester` for a subset).
   It works only inside Herdr's `hc` terminals. If it says you are outside one, tell the user and stop.
2. For a role reported `NEEDS YOU`, read its screen with `hc read --lines 0 <address>`. Trust and permission dialogs belong to the user: show them the question. Once it is cleared, run `team.sh brief <role>`.
3. Finished when `team.sh status` lists every requested role as `briefed`. Tell the user each role, its model, and that the workers share their plan limits with this session.

Setup ends there. Work starts when the user names it.

## Run an issue

1. **Pick the role.** Give small, well-defined work to the cheapest role that can do it, and keep `builder` for the hard issues. Keep one or two workers active at once unless the user asks for more.
2. **Isolate.** Create one worktree and branch per issue, install its dependencies (ignored files such as `node_modules` and `.env` are absent from a new worktree), then run `team.sh restart <role> --cwd <worktree>`. The restart also gives the worker a fresh, cheaper session and resends its brief.
3. **Assign.** Take the address from `team.sh status`, then `hc send <address> "<task>"`. State the issue, worktree, branch, files to start from, and what counts as done.
4. **Wait** with `hc wait --children any`, one per tool call. A report arrives as your next input, after the call ends.
5. **Test, then review.** Restart `tester` in the same worktree once the builder is finished, then have `reviewer` review the finished branch once. Send real findings back to the builder.
6. **Verify yourself.** Read the diff and run the tests before you repeat any worker's claim. When builder and reviewer run the same model, review risky changes (payments, migrations, permissions) yourself as well.
7. Finished when you have told the user the branch, what changed, what you verified and what remains unverified. Pushing, merging and changing issues wait for the user's approval.

## Change the team

- Different model for everyone from now on: edit the user's `team.conf`, then `team.sh restart <role>`.
- Different model once: `team.sh restart <role> -- <command...>`.
- Close the team: `team.sh down`. It leaves working roles running unless given `--force`; ask the user before forcing.

## Gotchas

- Codex, as lead or worker, must run with `--no-daemon`; otherwise its commands run outside this terminal. Its sandbox blocks `hc` by default: a Codex worker's report waits for the user's approval, so read its screen when it finishes or shows `blocked`. A Codex lead needs approval to run `team.sh`.
- `hc send` wraps text in an `<hc>` tag, so a slash command arrives as chat. Type it with keys: `hc keys <address> / c l e a r`, then `hc keys <address> enter`.
- With the Herdr window closed, `up` and `restart` run workers in the background. Run `team.sh up` after it reopens to show them.
- A worker blocked on a command outside `allow.conf` needs the user's decision. Show them the exact command.
- Workers are children of this terminal and end when it closes.
- `up` and `restart` move the user's focus to the workers tab for a few seconds, then return it.
