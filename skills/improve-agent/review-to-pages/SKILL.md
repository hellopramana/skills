---
name: review-to-pages
description: Turn a review, analysis, report or explanation into a local HTML page that is easy to read. Use only when the user calls it by name and wants a page to keep or share.
disable-model-invocation: true
---

# Review to pages

Write for a reader who has not seen the source and reads it once.

Before writing, read the whole source and settle who the reader is and what they need to do with it. If the user did not say, assume the likeliest reader and say so in your report. When the source is a design and not a text, look at every screen first. Do not edit the source unless the user asks you to; the page is a new file, saved in the folder the user names, or else beside the source (outside any project if the source is not a file). Keep temporary screenshots out of the project.

## Write

Read the `human-words` skill first, and write all the page's text by its Rewrite and Keep it true rules: headings, summary, body, captions and closed details. Skip its Answer section, since the result is a page and not a chat reply.

`human-words` runs only when the user calls it, so it is missing from your list of skills even when it is installed. Open the file itself with your file-reading tool, trying these in order until one opens:

1. `../human-words/SKILL.md`, from this skill's folder
2. `.claude/skills/human-words/SKILL.md`, then `.agents/skills/human-words/SKILL.md`, in the project
3. `~/.claude/skills/human-words/SKILL.md`, then `~/.agents/skills/human-words/SKILL.md`
4. [HUMAN-WORDS.md](HUMAN-WORDS.md) in this skill's folder: a copy that is always there, for when `human-words` is not installed

The installed one comes first because the user may have changed it.

These rules add what a page needs:

- **Say what happens to a person:** what they see, do and get back, then why it matters.
- **Use everyday words.** When a term is needed, explain it once, where it first appears.
- **Move codes, ids, file names and internal labels out of the running text.** If the reader may want to look them up, put them in a closed detail under the section they belong to.
- **Put the most important thing first.** In a report or analysis: a short summary, then any decisions and questions the source gives, then the details.
- **Give similar sections the same shape**, such as: what it is for, how it works, what works well, what is unclear.
- **Make each caption say what to look at** in its picture.
- **In running text, write whole sentences.** Three or more items become a list.

## Keep it true

Simpler words must carry the same claim.

- Keep every number, name, quote and condition exact. Keep the strength of each word: "most" stays "most", "can" stays "can".
- A guess stays a guess, said in words: "we think", "this is our reading".
- Where sources disagree, or one contradicts itself or looks wrong, give both sides, say where each comes from and tell the user.
- Say in the document what was not checked.
- Use only claims the source supports. Label your own opinion as yours.
- If you leave something out, or rank things differently from the source, say so.

## Build the page

Read [PAGE.md](PAGE.md) before building it.

## Finish

Do these in order.

1. **Go over all the text once with `human-words`**, and rewrite what still sounds stiff, technical or like AI. This comes before the comparison, so that the final words are the ones you check.
2. **Compare with the source, claim by claim.** One full pass, done when every factual sentence, caption and heading is matched.
3. **Read it cold**, from the top, as the reader. Rewrite anything you had to read twice, any term used before it is explained and any sentence that leans on something the reader has not seen. Change a sentence only if it was hard to read or not exact; leave a clear one alone. Explain only words the reader would not know, and let a rewrite grow only to add something needed.
4. **Run the browser check** in PAGE.md.
5. **Compare only the sentences changed after step 2**, by step 3, the browser check or feedback. Rewording for ease is where new errors get in.
6. **Report** where the page is saved, whether you used the installed `human-words` or the copy, what you checked and what you did not.

## Before and after

Invented examples.

**A code and jargon**

> Before: AUTH-214: session token TTL=300s causes premature invalidation.
>
> After: You are signed out after 5 minutes, which is too soon.
>
> In a closed detail: AUTH-214, session token setting.

**A guess**

> Before: Export failures likely attributable to memory exhaustion (unconfirmed).
>
> After: Exports are failing, probably because memory runs out. We have not confirmed this.

**A conflict**

> Before: Deleted-file retention inconsistency: help=30d, policy=90d.
>
> After: The help and the policy disagree about how long deleted files are kept. The help says 30 days and the policy says 90.

**A caption**

> Before: Figure 2: settings screen. Save button clipped at bottom edge; scrolling required.
>
> After: Look at the bottom edge: the Save button is cut off, so you have to scroll to reach it.
