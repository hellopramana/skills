# agent-team

Run a small team of AI agents, with one agent as the manager.

You talk to one agent, the **lead**. It turns your requests into tasks, gives them to up to four **workers**, and tells you the results. The workers write the code, review it, test it or do research, each in its own pane, so you can watch them.

It works inside [Herdr](https://herdr.dev), a terminal app for running several agents side by side.

- [Before you start](#before-you-start)
- [Install](#install)
- [Quick start](#quick-start)
- [Set up your team](#set-up-your-team)
- [Work with the team](#work-with-the-team)
- [Stop or hand over](#stop-or-hand-over)
- [Use the same team on another computer](#use-the-same-team-on-another-computer)
- [Settings](#settings)
- [Commands](#commands)
- [Update](#update)
- [Problems and fixes](#problems-and-fixes)
- [What has been tested](#what-has-been-tested)

## Before you start

You need:

- Herdr, with its `hc` and `herdr-app` commands. Other terminals don't work.
- `jq`
- At least one agent: Claude Code, Command Code, Codex or OpenCode. See [what has been tested](#what-has-been-tested).

Every worker uses your own plan or credits. Four workers use them up faster than one agent does.

## Install

```sh
npx skills add hellopramana/skills --skill agent-team
```

To edit the skill yourself, clone the repo and link it instead:

```sh
git clone https://github.com/hellopramana/skills.git && cd skills
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s "$PWD/skills/herdr/agent-team" ~/.claude/skills/agent-team   # Claude Code
ln -s "$PWD/skills/herdr/agent-team" ~/.agents/skills/agent-team   # Codex, OpenCode
```

## Quick start

1. Open your agent in a Herdr terminal, in your project folder.
2. Say **"set up my workers"**.
3. Answer a few questions. Nothing starts until you say yes.
4. Ask for something, for example: "Fix the login error when the email has a capital letter."

You talk to the agent in plain language. You don't need to run any scripts yourself.

## Set up your team

What the lead asks depends on what you have set up before:

| Situation | What happens |
|---|---|
| First time ever | A short wizard: template, workers and names, agents and models, then a final check |
| A new project, and you have a default team | One question: use your default team, or customize it for this project? |
| A project you already set up | No setup questions; the team starts |

There are three templates to start from. The lead suggests one based on your project, and you can change anything in it.

| Template | Good for | Workers |
|---|---|---|
| App | Products with logic, data and an interface | builder, reviewer, ui, tester |
| Website | Marketing sites and Shopify themes | ui, builder, reviewer |
| Research | Design analysis, research and writing | researcher, writer, reviewer |

What each worker does:

| Role | Job |
|---|---|
| builder | Writes the harder code, and handles git and GitHub |
| ui | Builds pages, components, styling and interface text |
| reviewer | Reviews finished work and answers questions about the project; never edits |
| tester | Writes and runs tests |
| researcher | Finds facts and says where each one came from; never edits a source |
| writer | Turns findings into a clear document |

You can name workers, such as "Maya" for the builder, or add a second builder. You can also invent a role: tell the lead what it should do. A team has one to four workers.

## Work with the team

Say what you want, and the lead decides who does it. A coding task usually goes like this:

1. The lead asks a worker for any facts it needs.
2. A worker builds it in a separate branch and folder (a git worktree), so your main branch isn't touched.
3. The tester tests it and the reviewer reviews it.
4. The lead tells you what changed, who checked what, and what nobody checked.
5. Pushing, opening a pull request and merging wait for your approval.

**The lead only manages.** In Claude Code, a guard stops the lead from editing the project or running its own commands while the team is running. To allow it for one task, say **"do this one yourself"**. The guard comes back afterwards, or after 30 minutes at the latest. It keeps the lead from drifting into the work, but it isn't a security lock. Other agents have only the written rule.

Things you can say:

- "What is everyone working on?"
- "Use a stronger model for the builder."
- "Ask the reviewer how payments work in this project."
- "Add a tester to this team."

## Stop or hand over

Say "close the team". The lead first lists unfinished work, such as busy workers, uncommitted files and commits that aren't pushed. Then you choose:

| Choice | What happens |
|---|---|
| **Pause** | Workers close and the setup stays, so the same team can start again later |
| **Hand over** | The lead also saves a summary. Open a new session, say "set up my workers", and the new lead continues from it |
| **Remove** | Workers close and this project's team settings are deleted, after you see the list and agree |

None of these deletes code, branches or your default team. The workers' conversations are lost in all three.

## Use the same team on another computer

1. Say "export this team to the repo". This creates an `.agent-team` folder in your project.
2. Commit and push it. Anyone who can read the repo can read this folder.
3. On the other computer, pull the project and say "import the team from the repo".

Importing shows you every command and role description, and saves nothing until you approve. Read them first, especially in a repo that isn't yours, because those commands will run on your computer.

## Settings

Everything is saved on your computer in `~/.config/agent-team`:

| Path | What it holds |
|---|---|
| `team.conf` | Your default team |
| `projects/` | Teams for single projects, and handover summaries |
| `roles/<role>.md` | Your own role descriptions; one with the same name replaces the built-in one |
| `allow.conf` | Commands a Command Code worker may run without asking |

The lead writes the team files for you. Each line is one worker:

```
role [name] | command that starts it
builder Maya | claude --model claude-sonnet-5-6 --effort medium
```

`allow.conf` applies only to Command Code workers inside a git worktree. By default it allows test commands, `git add`, `git commit -m` and reporting to the lead; everything else asks you first. Test commands run the project's code, so remove those lines for a project you don't trust. Run `team.sh config` to create your own copy.

## Commands

The lead runs these for you. They are listed here in case you want to look inside or fix something. The script is `scripts/team.sh`.

| Command | What it does |
|---|---|
| `setup` | Show what is set up for this project |
| `save default` or `save project` | Save a team |
| `up` | Start the team, or show workers that are hidden |
| `status` | List the workers and what they are doing |
| `restart <role>` | Give a worker a fresh session |
| `brief <role>` | Send a worker its role description again |
| `check` | List unfinished and unpushed work; changes nothing |
| `down` | Pause the team |
| `handover` | Save a summary for the next lead |
| `remove` | Show what removing the setup would delete; `--yes` does it |
| `export`, `import` | Copy a team to or from the repo |
| `solo`, `solo off` | Turn the guard off, or on again |
| `config` | Create your own settings files |

Run `team.sh` with no arguments for every option.

## Update

```sh
npx skills update agent-team -g   # leave out -g if you installed it in one project
```

If you cloned the repo, run `git pull` in it instead.

A lead that is already running keeps its old instructions. In its session, type `/agent-team Load the updated skill. Keep my current workers running.`

## Problems and fixes

**A worker is marked `NEEDS YOU`.** It is waiting at a question, often "Do you trust this folder?". Open its pane and answer it, then tell the lead.

**"Not inside a Herdr terminal".** Start your agent inside Herdr and try again.

**The workers are gone.** They close when the lead's terminal closes. Say "set up my workers" to start the team again. Files and commits are still there.

**The Herdr window was closed.** The workers keep running in the background. Open it again and ask the lead to show them.

**The guard isn't working.** It starts when the skill is used, and stops after `/clear` or `/resume`. Use the skill again, then look for it with `/hooks`.

**The project folder was moved or renamed.** The project counts as new. If the folder name is the same, the lead will see the old settings and can reuse them.

**"Another lead has a team here".** A different session already has workers on this project. Use that one, or close its team first.

## What has been tested

| Agent | As a worker | As the lead |
|---|---|---|
| Claude Code | Tested | Tested |
| Command Code | Tested | Not tested |
| Codex | Starts and takes its role, but needs your approval to report back | Not tested |
| OpenCode | Not tested | Not tested |

Tested on macOS only. The first-time wizard, the researcher and writer roles, and moving a team between two real computers have not been tried in everyday use yet.

Codex must be started with `--no-daemon`, or its commands run outside Herdr.

## Files in this skill

| Path | What it is |
|---|---|
| `SKILL.md` | The instructions the lead follows |
| `scripts/team.sh` | Starts, places and closes workers, and saves settings |
| `templates/` | The three starter teams |
| `roles/` | The built-in role descriptions |
| `allow.conf` | The default list of allowed commands |

## Licence

[MIT](../../../LICENSE)
