# Skills

These are the skills I use with my AI agents. A skill is a set of instructions that teaches an agent how to do one job well. They're written in the open `SKILL.md` format, which Claude Code, Codex, OpenCode and other agents can read.

I've grouped them by the tool they need or the job they help with.

### Herdr

You need [Herdr](https://herdr.dev) for these. They don't work anywhere else.

| Skill | What it does |
|---|---|
| [agent-team](skills/herdr/agent-team) | Turns your agent into the lead of a team of up to four worker agents, in a Herdr tab. A short wizard helps you set it up. [Read the guide](skills/herdr/agent-team/README.md) |

### Improve agent

These change how your agent works, whichever tool you use.

They wait until you call them by name: type `/quick-review` in Claude Code, for example, or `$quick-review` in Codex. OpenCode 2 follows the same setting as Claude Code. OpenCode 1 doesn't have that setting, so all the skill can do there is ask the agent to wait. I haven't checked other agents.

| Skill | What it does |
|---|---|
| [human-words](skills/improve-agent/human-words) | Rewrites a text, or the agent's last answer, so it sounds like a person wrote it. You get it straight in the chat |
| [quick-review](skills/improve-agent/quick-review) | Gives you a quick design review in plain words, straight in the chat |
| [review-to-pages](skills/improve-agent/review-to-pages) | Turns a review, analysis or report into a local HTML page that people understand the first time they read it. It follows the writing rules in `human-words` and carries its own copy, so you don't need to install both |

## Install

This installs `agent-team`. For another skill, use its name from the tables above.

```sh
npx skills add hellopramana/skills --skill agent-team
```

Want to change the skills yourself? Clone this repo, then link the skill into the folder your agent reads. For another skill, change both the name and the folder:

```sh
mkdir -p ~/.agents/skills ~/.claude/skills
ln -s "$PWD/skills/herdr/agent-team" ~/.agents/skills/agent-team   # Codex, OpenCode
ln -s "$PWD/skills/herdr/agent-team" ~/.claude/skills/agent-team   # Claude Code
```

## Add a skill

Create `skills/<category>/<name>/SKILL.md` and put a `name` and `description` in its frontmatter, the block at the top of the file. Then add the skill to the tables above.

If you change `human-words`, run `scripts/sync-human-words.sh` afterwards. It updates the copy inside `review-to-pages`. To only check whether that copy is up to date, add `--check`.

## Licence

[MIT](LICENSE)
