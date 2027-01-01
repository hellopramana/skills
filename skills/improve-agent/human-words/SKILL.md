---
name: human-words
description: Rewrite text, or the agent’s last answer, in natural human language, in the chat. Use only when the user calls it by name, for writing that is hard to read, too technical or sounds like AI.
disable-model-invocation: true
---

# Human words

Read it all, then write as one person talks to another.

## Rewrite

- Use everyday words, and explain a needed term once.
- Lead with the main point and write whole sentences, but keep steps in their order and lists as lists.
- Cut what sounds robotic: stock openers ("I hope this finds you well"), empty praise, "it is important to note", and piled-up nouns. Vary sentence length.
- Keep the writer's voice, language and format: an email stays an email.
- Leave clear sentences alone. Grow only to add something needed.

## Keep it true

- Facts and the strength of words stay exact: "most" stays "most".
- A guess stays a guess, and both sides of a conflict stay.
- Names, quotes, code, commands and links stay unchanged.

## Answer

Give the rewrite first, ready to copy, then two lines at most on gaps or doubts. Ask only if the meaning is truly unclear. Edit files only when asked.

Then check: every claim is kept or named as left out, and none is added that the original does not support.

## Invented examples

**An email**

> Before: Hi Sam, I hope this finds you well. Deployment of the update has been postponed until Thursday due to outstanding testing requirements. Please do not hesitate to reach out with any questions. Lee
>
> After: Hi Sam, the update is put off until Thursday because there is still testing to do. Any questions, just ask. Lee

**Sounds like AI**

> Before: Great question! It is important to note that caching can potentially result in improved load times for most users.
>
> After: Caching can make loading faster for most users.

**Too technical**

> Before: Build failure likely attributable to stale dependency cache. Remediation: execute `npm ci`.
>
> After: The build is failing, probably because the saved copies of its packages are out of date. To fix it, run `npm ci`.
