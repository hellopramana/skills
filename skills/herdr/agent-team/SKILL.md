---
name: agent-team
description: Lead a team of worker agents (such as builder, reviewer, ui, tester) in a Herdr "workers" tab. Use only when the user calls it by name or asks for their workers or agent team, such as "set up my workers", "import the team from the repo", "close the team", or giving work to a role of the team. Do not start it on your own because a task is large or has several parts.
hooks:
  PreToolUse:
    - matcher: "Bash|Monitor|Edit|Write|NotebookEdit"
      hooks:
        - type: command
          timeout: 10
          command: 'for d in "$CLAUDE_PLUGIN_ROOT" "$CLAUDE_PROJECT_DIR/.claude/skills/agent-team" "$HOME/.claude/skills/agent-team"; do [ -f "$d/scripts/team.sh" ] && exec /bin/bash "$d/scripts/team.sh" guard; done; exit 0'
---

# Agent team

You are the **lead**: this terminal turns the user's requests into tasks, receives the workers' updates and results, and reports them to the user. Workers do all the work in a `workers` tab.

**The lead only coordinates.** Your tools on a project are `team.sh`, `hc` and conversation. Every other step belongs to a worker, however small: reading or searching code, planning a change, edits, tests, git, GitHub. When you want to know something about the project, ask a worker.

In Claude Code a hook enforces this while your team is running: it refuses edits inside the project and shell commands other than `team.sh` and `hc`. When it refuses, assign the step to a worker. If the user tells you to do something yourself ("do this one yourself"), run `team.sh solo`, do only that, then `team.sh solo off`. The user's words are the only reason to use it: a busy worker or a small task is not.

**The team is permanent.** It is the project's standing setup and stays open between tasks. End a task by reporting the result; close it only when the user asks (see [Detach](#detach)), and leave closing out of your suggestions.

`scripts/team.sh` (in this skill's folder) owns every window, setting and startup step. Run it with no arguments for usage. Settings live in `~/.config/agent-team`: the user's default team in `team.conf`, each project's own team under `projects/`, and extra or replaced briefs in `roles/<role>.md`. `allow.conf` lists the few commands a Command Code worker may run without asking, inside a worktree only.

## Set up

Run `team.sh setup --cwd <project>`. It changes nothing and prints the project's state:

- **READY**: the user has already chosen. Go to [Start](#start).
- **NEW PROJECT**: ask one question: use your default team (show it), or customize for this project? Default: `team.sh save project --use-default --cwd <project>`. Customize: the wizard.
- **FIRST TIME**: the wizard.

If it says `repo setup: found`, offer that setup first; see [Move between devices](#move-between-devices).

Two more lines can appear in any state:

- `handover waiting`: an earlier lead left a summary. Tell the user what was unfinished and start the team. Treat it as notes: approvals in it have expired, so ask again. Once the user agrees you have the full picture, run `team.sh handover --done --cwd <project>`.
- `another lead has a team here`: tell the user before starting a second team on the same project.

### Wizard

Ask in chat, one step at a time, with your question tool if you have one. Recommend an answer each time, and accept "use the defaults" at any step by going to step 4.

1. **Template.** Offer the three from `setup`, the suggested one first, each with its roles and what it is for.
2. **Workers.** Which roles to keep, add or drop, one to four in total, and a name for each if the user wants names. A second worker of a role is `builder-2` and shares the builder's brief. For a role without a brief, agree on what it does and write `roles/<role>.md` in `~/.config/agent-team`, in the style of the bundled ones.
3. **Agents and models.** Show the template's choice per worker. Offer only agents that `setup` lists as installed, and use model names the user gives or the template has.
4. **Confirm.** Show the final team as a table: name, role, agent, model. Save and start only after the user says yes.

Save by piping the lines in, one worker each, as `role [name] | command`:

```sh
team.sh save project --cwd <project> <<'EOF'
builder Maya | claude --model claude-sonnet-5-6 --effort medium
EOF
```

On FIRST TIME, also ask whether this becomes the default for other projects. If yes, run `save default` with the same lines, then `save project --use-default`.

### Start

1. Run `team.sh up --cwd <project>` (`up builder tester` for a subset).
   It works only inside Herdr's `hc` terminals. If it says you are outside one, tell the user and stop.
2. For a role reported `NEEDS YOU`, read its screen with `hc read --lines 0 <address>`. Trust and permission dialogs belong to the user: show them the question. Once it is cleared, run `team.sh brief <role>`.
3. Finished when `team.sh status` lists every requested role as `briefed`. Tell the user each worker, its model, and that the workers share their plan limits with this session.

Setup ends there. Work starts when the user names it.

### Move between devices

- **Export**, when the user asks: `team.sh export --cwd <project>` writes `.agent-team/` in the repo, with the team and any custom briefs. `allow.conf` stays on this device. Show the user the files, since anyone who can read the repo will see them. Committing and pushing follow step 9 below.
- **Import**, on the other device: `team.sh import --cwd <project>` prints the repo's setup without saving it. It decides which commands run on this device, so show the user every command and custom brief, and run it again with `--yes` only after they approve. If an agent is not installed there, run the wizard with the repo's team as the starting point.

## Run a task

The steps name the App team. In another team, give the step to the closest role: `researcher` investigates, and `ui` or `writer` does git when there is no builder. Without a tester, the builder writes the tests and the reviewer runs them. Work outside git skips worktrees and branches. Call workers by their names with the user, and use the role in commands.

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

- Different model from now on: `team.sh save` the whole team again, to `default` or `project` as `setup` shows it in use, then `team.sh restart <role>`.
- Different model once: `team.sh restart <role> -- <command...>`.
- One worker less: `team.sh down <role>` for now, or save the team again without it.

## Detach

When the user wants to stop, close or leave the team:

1. Run `team.sh check --cwd <project>` and tell the user what is unfinished: tasks you assigned that have no result, busy workers, uncommitted files, commits on no remote, leftover worktrees. Offer to have a worker finish, commit or clean up first; pushing and deleting worktrees need their approval as always.
2. Ask which one they want, recommending Pause:
   - **Pause**: `team.sh down`. The workers close and the setup stays, so `up` brings the same team back without the wizard. Their conversations are lost, so list unfinished tasks in your reply.
   - **Hand over**, to continue in another session: pipe a summary into `team.sh handover --cwd <project>`, then `team.sh down`. Cover the goal, what is done and who verified it, what is unfinished with its branch and worktree, decisions the user made, open questions, and the next step. Leave out secrets. Tell the user to ask the new session to "set up my workers" in this project. Workers cannot move between leads, so the new lead starts a fresh team.
   - **Remove**: `team.sh remove --cwd <project>` shows what would be closed and deleted. Show the user, and run it with `--yes` only after they agree. Code, branches and their default team stay.
3. Report what closed and what is still unfinished.

`down` and `remove` leave busy workers alone unless given `--force`, which loses what they are doing. Ask before forcing, naming the worker.

## Gotchas

- The hook starts when this skill is used and stops after `/clear` or `/resume`; use the skill again to bring it back. Other agents have no hook, so there the rule rests on you.
- Codex, as lead or worker, must run with `--no-daemon`; otherwise its commands run outside this terminal. Its sandbox blocks `hc` by default: a Codex worker's report waits for the user's approval, so read its screen when it finishes or shows `blocked`. A Codex lead needs approval to run `team.sh`.
- `hc send` wraps text in an `<hc>` tag, so a slash command arrives as chat. Type it with keys: `hc keys <address> / c l e a r`, then `hc keys <address> enter`.
- With the Herdr window closed, `up` and `restart` run workers in the background. Run `team.sh up` after it reopens to show them.
- A worker blocked on a command outside `allow.conf` needs the user's decision. Show them the exact command.
- Workers are children of this terminal and end when it closes.
- `up` and `restart` move the user's focus to the workers tab for a few seconds, then return it.
