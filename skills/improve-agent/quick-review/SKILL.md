---
name: quick-review
description: Review or plainly explain a design, answered in the chat. Use only when the user calls it by name, for quick feedback on a screen, mockup, page, app or UI code.
disable-model-invocation: true
---

# Quick review

A short chat answer, clear on one reading. Leave no files in the user’s project, and change the design only when asked.

## 1. Look

Before judging, open the link or file and look at every screen given. Run or render only if that installs and writes nothing in the project; temporary screenshots outside it are fine. In design tools, only read: no edits, comments or moves. If you could only read the code, say so. For a large file, look at the main flows and say which parts you skipped.

Done when each screen is looked at, or listed as skipped or not opened.

## 2. Judge

Judge against the design's goal; if none is stated, say what you assumed. Check the user's design system when the project or a connected tool makes it easy to find; otherwise say it was not compared.

## 3. Answer

Give one answer in this shape, readable in about a minute; limits cover all screens together. Go longer only when asked.

1. **Verdict:** one or two sentences; a separate one per screen only if they differ a lot.
2. **What works:** up to three points.
3. **What to fix first:** at most about five points, most important first. Each says what a person sees, why it matters and what to change.
4. **Questions** only the designer can answer: up to three.
5. **Not checked:** what you could not open or did not test.

For one or two screens, give at most two points under What works and two lines under Not checked.

Name places by screen and element ("Checkout, the Pay now button"), never by id. Name an untitled screen by what it shows.

If more than five matter, say in one line that the user can run review-to-pages, if installed, for a page. Do not start it yourself.

For an explanation instead of a review, drop the shape: say what a person sees, does and gets back, then why it matters, and what you did not check.

## Words and truth

- Use everyday words; explain only those the reader would not know, once. When rewording, change only what is hard to read or inexact, and add length only if needed.
- Keep what you see apart from what you guess ("I think") and what you prefer ("my taste").
- Quote on-screen words and numbers exactly. Give exact size or contrast figures only if measured or read from the design. A size estimated from a screenshot is fine when called an estimate ("about 20 px tall").
- Where the design contradicts itself (two prices, two names), give both and ask which is right.
- Before sending, check each claim against the screen it is about.

## Examples

Invented.

> Seen: at the bottom of the checkout screen, "Pay now" and "Cancel" have the same size and colour.
>
> Write: **Checkout, bottom buttons.** "Pay now" and "Cancel" look the same, so someone could cancel by mistake. Fill "Pay now" with colour and leave "Cancel" as an outline.

> Seen: the search screen is blank before you type.
>
> Write: **Search, before typing.** The screen is blank. I think new people may not know what they can search for. Show two or three example searches.

> Seen: the list says "Remove" and the detail screen says "Delete".
>
> Write: **Question:** do "Remove" on the list and "Delete" on the detail screen do the same thing? If so, use one word for both.
