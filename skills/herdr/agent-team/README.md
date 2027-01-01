# agent-team

This skill gives you a small team of AI agents, with one of them as the manager.

You only talk to the manager, called the **lead**. Tell it what you need, and it splits the work into tasks, hands them to up to four **workers** and comes back to you with the results. The workers do the actual work: writing code, reviewing, testing or research. Each one has its own pane, so you can watch what it's doing.

It all runs inside [Herdr](https://herdr.dev), a terminal app for running several agents side by side.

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

You'll need:

- Herdr, with its `hc` and `herdr-app` commands. Other terminals don't work.
- `jq`
- At least one agent: Claude Code, Command Code, Codex or OpenCode. See [what has been tested](#what-has-been-tested).

Keep in mind that every worker uses your own plan or credits, so four workers go through them faster than one agent.

## Install

```sh
npx skills add hellopramana/skills --skill agent-team
```

If you want to change the skill yourself, clone the repo and link it instead:

```sh
git clone https://github.com/hellopramana/skills.git && cd skills
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s "$PWD/skills/herdr/agent-team" ~/.claude/skills/agent-team   # Claude Code
ln -s "$PWD/skills/herdr/agent-team" ~/.agents/skills/agent-team   # Codex, OpenCode
```

## Quick start

1. Open your agent in a Herdr terminal, in your project folder.
2. Start the skill in one of two ways:
   - say **"set up my workers"**, or
   - call it by name: `/agent-team` in Claude Code, or `$agent-team` in Codex.
3. Answer a few questions. Nothing starts until you say yes.
4. Ask for what you need, for example: "Fix the login error when the email has a capital letter."

That's it. You just talk to the lead normally, and it runs the scripts for you.

The skill waits for you to ask. It's told not to start a team on its own, even for a big task.

## Set up your team

How much the lead asks depends on what you've already set up:

| Situation | What happens |
|---|---|
| First time ever | A short wizard: template, workers and names, agents and models, then a final check |
| A new project, and you have a default team | One question: use your default team, or customize it for this project? |
| A project you already set up | No setup questions; the team starts |

You don't have to start from nothing. There are three templates, and the lead suggests the one that seems to fit your project. You can change anything in it.

| Template | Good for | Workers |
|---|---|---|
| App | Products with logic, data and an interface | builder, reviewer, ui, tester |
| Website | Marketing sites and Shopify themes | ui, builder, reviewer |
| Research | Design analysis, research and writing | researcher, writer, reviewer |

Here's what each worker does:

| Role | Job |
|---|---|
| builder | Writes the harder code, and handles git and GitHub |
| ui | Builds pages, components, styling and interface text |
| reviewer | Reviews finished work and answers questions about the project; never edits |
| tester | Writes and runs tests |
| researcher | Finds facts and says where each one came from; never edits a source |
| writer | Turns findings into a clear document |

Give your workers names if you like, such as "Maya" for the builder. You can also add a second builder, or make up a role of your own by telling the lead what it should do. A team can have one to four workers.

## Work with the team

Say what you want, and the lead works out who should do it. A coding task usually goes like this:

1. The lead asks a worker for any facts it needs.
2. A worker builds it in a separate branch and folder (a git worktree), so your main branch isn't touched.
3. The tester tests it and the reviewer reviews it.
4. The lead tells you what changed, who checked what, and what nobody checked.
5. You decide what happens next. Nothing is pushed, merged or opened as a pull request until you approve it.

**The lead only manages.** It's easy for a lead to start doing the work itself, so in Claude Code a guard stops it from editing the project or running its own commands while the team is running. If you do want the lead to handle something, say **"do this one yourself"**. The guard comes back when that's done, or after 30 minutes at the latest. It's there to keep the lead on track, but it isn't a security lock. Other agents don't have the guard, only the written rule.

Some things you can say:

- "What is everyone working on?"
- "Use a stronger model for the builder."
- "Ask the reviewer how payments work in this project."
- "Add a tester to this team."

## Stop or hand over

When you're done, say "close the team". Before anything closes, the lead tells you what's unfinished, such as busy workers, uncommitted files and commits that aren't pushed. Then you choose:

| Choice | What happens |
|---|---|
| **Pause** | Workers close and the setup stays, so the same team can start again later |
| **Hand over** | The lead also saves a summary. Open a new session, say "set up my workers", and the new lead continues from it |
| **Remove** | Workers close and this project's team settings are deleted, after you see the list and agree |

Your code, branches and default team are safe whichever you pick. What you do lose, in all three, is the workers' conversations.

## Use the same team on another computer

1. Say "export this team to the repo". This creates an `.agent-team` folder in your project.
2. Commit and push it. Anyone who can read the repo can read this folder.
3. On the other computer, pull the project and say "import the team from the repo".

Before it saves anything, the lead shows you every command and role description and waits for your approval. Do read them, especially if the repo isn't yours, because those commands will run on your computer.

## Settings

Your settings are saved on your computer, in `~/.config/agent-team`:

| Path | What it holds |
|---|---|
| `team.conf` | Your default team |
| `projects/` | Teams for single projects, and handover summaries |
| `roles/<role>.md` | Your own role descriptions; one with the same name replaces the built-in one |
| `allow.conf` | Commands a Command Code worker may run without asking |

The lead writes the team files for you, but they're easy to read. Each line is one worker:

```
role [name] | command that starts it
builder Maya | claude --model claude-sonnet-5-6 --effort medium
```

`allow.conf` is only for Command Code workers inside a git worktree. To start with, they can run test commands, `git add` and `git commit -m`, and report to the lead. They ask you before anything else. Test commands run the project's own code, so take those lines out if you don't trust the project. To get your own copy of the file, run `team.sh config`.

## Commands

You don't need these day to day, because the lead runs them for you. They're here in case you want to look inside or fix something. They all belong to one script, `scripts/team.sh`.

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

To see every option, run `team.sh` on its own.

## Update

```sh
npx skills update agent-team -g   # leave out -g if you installed it in one project
```

If you cloned the repo, run `git pull` inside it instead.

A lead that's already running won't notice the update. In its session, type `/agent-team Load the updated skill. Keep my current workers running.`

## Problems and fixes

**A worker is marked `NEEDS YOU`.** The worker is stuck at a question only you should answer, often whether you trust the folder. Open its pane, answer it, then tell the lead.

**"Not inside a Herdr terminal".** Start your agent inside Herdr and try again.

**The workers are gone.** Workers close when the lead's terminal closes. Your files and commits are still there. Say "set up my workers" to start the team again.

**The Herdr window was closed.** Don't worry, the workers keep running in the background. Open the window again and ask the lead to show them.

**The guard isn't working.** The guard starts when the lead uses the skill, and stops after `/clear` or `/resume`. Use the skill again, then type `/hooks` to check that it's back.

**The project folder was moved or renamed.** The skill now sees it as a new project. If the folder still has the same name, the lead can find the old settings and reuse them.

**"Another lead has a team here".** Another session already has workers on this project. Carry on in that one, or close its team first.

## What has been tested

| Agent | As a worker | As the lead |
|---|---|---|
| Claude Code | Tested | Tested |
| Command Code | Tested | Not tested |
| Codex | Starts and takes its role, but needs your approval to report back | Not tested |
| OpenCode | Not tested | Not tested |

I've only tested this on macOS. Three things haven't been tried in everyday use yet: the first-time wizard, the researcher and writer roles, and moving a team between two real computers.

If you use Codex, start it with `--no-daemon`. Otherwise its commands run outside Herdr.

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
