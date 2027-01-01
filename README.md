# Skills

My agent skills, in the open `SKILL.md` format that Claude Code, Codex, OpenCode and other agents read.

Skills are grouped by the tool or purpose they are for.

### Herdr

These work only inside [Herdr](https://herdr.dev).

| Skill | What it does |
|---|---|
| [agent-team](skills/herdr/agent-team) | Lead a team of up to four worker agents in a Herdr tab, set up by a short wizard |

### Improve agent

These change how an agent works, in any tool.

They run only when you call them, for example `/quick-review` in Claude Code or `$quick-review` in Codex. OpenCode 2 follows the same setting as Claude Code. OpenCode 1 has no such setting, so it cannot be enforced there: the description only asks the agent to wait. Other agents have not been checked.

| Skill | What it does |
|---|---|
| [human-words](skills/improve-agent/human-words) | Rewrite text, or the agent's last answer, in natural human language, straight in the chat |
| [quick-review](skills/improve-agent/quick-review) | Review a design quickly, in plain words, straight in the chat |
| [review-to-pages](skills/improve-agent/review-to-pages) | Turn a review, analysis or report into a local HTML page a person understands on first reading |

## Install

Swap `agent-team` and its folder for any skill in the tables above.

```sh
npx skills add hellopramana/skills --skill agent-team
```

Or, to edit the skills yourself, clone this repo and link a skill into the folder your agent reads:

```sh
mkdir -p ~/.agents/skills ~/.claude/skills
ln -s "$PWD/skills/herdr/agent-team" ~/.agents/skills/agent-team   # Codex, OpenCode
ln -s "$PWD/skills/herdr/agent-team" ~/.claude/skills/agent-team   # Claude Code
```

## agent-team

Needs [Herdr](https://herdr.dev) (`hc` and `herdr-app`), `jq`, and the agents you choose. It does not work in other terminals.

Ask your agent to "set up my workers". The first time, it asks which template, roles, names and models you want, and starts nothing until you agree.

| Template | Workers |
|---|---|
| App | builder, reviewer, ui, tester |
| Website | ui, builder, reviewer |
| Research | researcher, writer, reviewer |

You can keep one default team and give a project its own. Both are saved in `~/.config/agent-team`. To use a project's team on another computer, ask your agent to export it to the repo, then import it there. Importing shows you the commands and waits for your approval.

While a team runs, the lead only manages it. In Claude Code a hook stops the lead from editing the project or running other commands itself; say "do this one yourself" to allow it for one task. Other agents only follow the written rule.

To stop, ask your agent to pause the team (same team next time), hand it over to a new session, or remove its setup from a project. It first tells you about unfinished work, and never deletes code or branches.

Workers keep running when the Herdr window is closed. `team.sh up` shows any that started in the background.

Command Code workers in a git worktree may run a few commands without asking, listed in `~/.config/agent-team/allow.conf`: tests, `git add`, `git commit -m` and reporting to the lead. Everything else still asks. Test commands run the project's code, so remove those lines if you don't trust it.

| Agent | As worker | As lead |
|---|---|---|
| Claude Code | tested | tested |
| Command Code | tested | not tested |
| Codex | starts and takes its brief; reporting back needs your approval | not tested |
| OpenCode | not tested | not tested |

Tested on macOS only.

## Add a skill

Create `skills/<category>/<name>/SKILL.md` with `name` and `description` in its frontmatter, then add it to the list above.

## Licence

[MIT](LICENSE)
