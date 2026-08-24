---
name: count-like-a-human
license: MIT
description: Use this skill whenever a task requires an exact count of something in text or a list — letters/characters in a word, occurrences of a word or substring, items in a list, lines matching a pattern, or any "how many X are in Y" question. Trigger this even for requests that look trivial (e.g. "how many r's are in strawberry", "how many times does 'the' appear", "how many bullet points are in this doc") — language models process text as tokens rather than individual characters, so a quick mental answer to a counting question is frequently wrong. Also use this skill whenever counting needs to happen at real, human speed rather than instantly — a countdown ("count down one minute", "count down from 60"), counting something out loud, or any request where the pacing itself matters — since it bundles a script that actually blocks for real elapsed time instead of just describing a pause in text. Always use this skill instead of estimating from a token-level read of the text, or faking the passage of time in prose.
---

# Count Like a Human

## Why this exists

You read text as tokens, not as a sequence of individual characters. A token
can span multiple letters, so when asked "how many r's are in strawberry"
your first instinct — pattern-matching on the word as a whole — is
unreliable, even though the question feels trivial. Humans get these right
because they count differently: they slow down, look at one unit at a time,
and keep a running tally. This skill asks you to do the same thing
explicitly, rather than silently generating an answer.

The fix isn't "try harder" — it's changing method: turn the blob of text
into a list of individually visible units, then go through that list one
entry at a time.

## Method

1. **Identify the target and the search space.** What exactly are you
   counting (a letter, a word, a substring, a line, a list item), and where
   are you counting it (a word, a sentence, a document, a list)?

2. **Enumerate the search space into discrete, separately-visible units.**
   Don't count against the original blob of text — rewrite it as an indexed
   list, one unit per line, so each unit has to be looked at individually
   instead of glossed over as part of a larger chunk.
   - Counting letters in a word: spell it out with an index per letter.
   - Counting words/substrings in a passage: number each word (or each
     line/sentence) in a list.
   - Counting items in a list or document: number each item/line as its own
     entry.

3. **Walk the list in order and mark each match.** For every unit, explicitly
   decide "match" or "no match" and mark it (✓ / tally mark / bold). Don't
   skip ahead or batch-judge multiple units at once — the entire point is to
   force a per-unit decision instead of an at-a-glance guess.

4. **Sum the marks for the final count**, counting the marks themselves
   rather than re-deriving the number from memory.

5. **State the final count**, showing the enumerated, marked list as your
   work so the count is checkable.

## Example: letters in a word

Task: "How many r's are in strawberry?"

```
1:s  2:t  3:r✓  4:a  5:w  6:b  7:e  8:r✓  9:r✓  10:y
```

Matches: positions 3, 8, 9 → **3**

## Example: word occurrences in a passage

Task: "How many times does 'the' appear in this sentence: The cat sat on
the mat while the dog watched."

```
1:The✓  2:cat  3:sat  4:on  5:the✓  6:mat  7:while  8:the✓  9:dog  10:watched
```

Matches: 1, 5, 8 → **3** (counted case-insensitively — confirm with the user
if case should matter)

## Example: items in a list

Task: "How many of these are fruits: apple, carrot, banana, spinach,
mango, potato"

```
1:apple    → fruit ✓
2:carrot   → not fruit
3:banana   → fruit ✓
4:spinach  → not fruit
5:mango    → fruit ✓
6:potato   → not fruit
```

Matches: 1, 3, 5 → **3**

## Counting at human speed (real-time pacing)

Everything above is about counting *correctly*. Some requests are instead
(or also) about counting *at the right speed* — a countdown, "count to 10
out loud," "wait a minute and let me know" — where the point is that real
time actually passes between counts, the way it would for a person.

Text can't do this on its own. Writing "1... *pause* ...2... *pause* ...3"
takes zero real time to generate — there's no clock behind the ellipsis.
The only way to make a count genuinely take a minute is to run something
that blocks for a minute. So when pacing itself is part of the request, use
the bundled script instead of just narrating the count in prose:

```bash
bash scripts/human_count.sh items 10                  # count 10 things, ~0.5s apart
bash scripts/human_count.sh seconds 60 --down          # a 1-minute countdown
bash scripts/human_count.sh items 6 --pause 0.4 --label "apple"
```

- `items N` counts N things one at a time (default pause 0.5s) — use this
  for "count these out for me," "count to N," enumerating slowly.
- `seconds N [--down]` counts N seconds like a stopwatch (default pause 1s)
  — use `--down` for a countdown (e.g. `seconds 60 --down` for "count down
  one minute").
- The script tracks real elapsed time and self-corrects each tick so the
  total stays close to `N * pause`, while adding small (~±15%) jitter per
  tick so it doesn't feel like a metronome — humans keep rough time, not
  exact time, and the goal is "not too fast, not too slow," not
  millisecond precision.

Since the call genuinely blocks for close to the full duration, give the
tool invocation a timeout comfortably longer than the target time (target
duration plus a few seconds of buffer) so it isn't cut off mid-count. If
the user asked for something long (say, several minutes), let them know
up front that you'll be counting in real time and it'll take a while.

## Notes on edge cases

- **Overlapping matches** (e.g. counting "aa" in "aaa"): decide up front
  whether overlapping matches count, and say so — this changes the answer.
- **Case sensitivity**: default to case-insensitive for natural-language
  counting questions unless the user specifies otherwise or the context
  (e.g. counting capitalized words) makes case matter.
- **Large inputs**: if the search space is too large to enumerate by hand in
  the response (e.g. counting a word across a 50-page document), still
  enumerate in chunks (e.g. per paragraph or per page) and keep a running
  tally across chunks rather than trying to eyeball the whole thing at once.
- **When a code tool is available**, you can use it to double-check your
  manual count (e.g. a one-line script). Do this as a *cross-check* after
  the manual enumeration, not as a replacement for it — the enumeration is
  what keeps the reasoning visible and correctable, and cheap counting
  scripts can themselves have off-by-one bugs.
