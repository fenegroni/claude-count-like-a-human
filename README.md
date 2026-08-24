# count-like-a-human

A [Claude Code](https://claude.com/claude-code) skill that makes Claude count the way a person does: one unit at a time, with the work shown — instead of pattern-matching a token-level guess.

It covers two related problems:

1. **Counting accurately.** LLMs read text as tokens, not individual characters, so quick answers to questions like "how many r's are in strawberry" are unreliable. This skill has Claude enumerate the search space into an indexed list and mark each match one at a time, so the count is both more reliable and checkable.
2. **Counting at the right speed.** A countdown or "count to 10 out loud" implies real time passing between counts — but text alone can't do that; writing "1... *pause* ...2" takes zero real time no matter how it's phrased. This skill bundles [`scripts/human_count.sh`](scripts/human_count.sh), which actually blocks for real wall-clock time (with small human-like jitter, self-corrected so the total stays on target) rather than faking a pause in prose.

## Install

Download the [`.skill` release](../../releases) (or clone this repo) and drop the folder into your Claude Code skills directory, or use Claude's skill-creator to package/install it.

## Examples

**Accuracy:**
> How many times does the letter 's' appear in 'Mississippi'?

```
1:M  2:i  3:s✓  4:s✓  5:i  6:s✓  7:s✓  8:i  9:p  10:p  11:i
Matches: positions 3, 4, 6, 7 → 4
```

**Pacing:**
> Give me a 12 second countdown.

Runs `scripts/human_count.sh seconds 12 --down`, which genuinely takes ~12 seconds and ends on 0 — not an instantly-generated wall of text.

## Testing

[`evals/evals.json`](evals/evals.json) has the test cases used to validate this skill — a mix of accuracy checks (letters, words, list items against a threshold) and timing checks (real elapsed wall-clock time for paced/countdown requests).

## How it works

See [`SKILL.md`](SKILL.md) for the full instructions Claude follows.

## License

[MIT](LICENSE)
