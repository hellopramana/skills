# Skills

My agent skills, in the open `SKILL.md` format that Claude Code, Codex, OpenCode and other agents read.

Skills are grouped by the tool or purpose they are for.

### Herdr

These work only inside [Herdr](https://herdr.dev).

| Skill | What it does |
|---|---|
| [agent-team](skills/herdr/agent-team) | Lead a team of worker agents (builder, reviewer, ui, tester) in a Herdr tab |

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

Needs [Herdr](https://herdr.dev) (`hc` and `herdr-app`), `jq`, and the agents named in `team.conf`. It does not work in other terminals.

```sh
skills/herdr/agent-team/scripts/team.sh config   # create your own settings
```

Choose agents and models in `~/.config/agent-team/team.conf`. Then ask your agent to "set up my workers".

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
