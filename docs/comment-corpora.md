# Comment corpora

Where `mix comments`' thresholds come from, and what it takes to move one.

Measured 2026-08-08. The method: extract every `#` run and every paragraph of
a `@moduledoc`, `@doc` or `@typedoc` from `lib/**/*.ex`, drop indented
samples, fenced blocks and `iex>` lines, and count. A *unit* is one such run
or paragraph. Rates below are the share of units carrying the trait, except
`you/kw`, which is occurrences per thousand words.

## Reference set

Thirteen corpora, 19,588 units, 338,901 words. Chosen for governance (core
team or long-lived maintainer), for genre coverage (four applications, nine
libraries), and for lineage spread.

| corpus | at | units | words |
| --- | --- | --- | --- |
| elixir (`lib/elixir`) | `0bd52d4` | 7,893 | 141,344 |
| mix (`lib/mix`) | `0bd52d4` | 1,666 | 31,803 |
| ex_unit (`lib/ex_unit`) | `0bd52d4` | 486 | 8,043 |
| logger (`lib/logger`) | `0bd52d4` | 229 | 3,670 |
| ecto | `270acebe` | 2,132 | 40,281 |
| oban | `9d0e636` | 772 | 11,373 |
| plug | `d2580b0` | 695 | 12,384 |
| phoenix | v1.8.9 | 1,403 | 22,923 |
| phoenix_live_view | v1.1.32 | 1,242 | 20,333 |
| realtime (Supabase) | `744c6d6` | 691 | 11,072 |
| livebook | `1c0941f` | 2,080 | 29,485 |
| horde | `d5c941f` | 156 | 3,546 |
| libcluster | `6d8c11f` | 143 | 2,644 |

## Measurements

| corpus | 2+causal | semicolon | dash pair | justification | comment p90 | doc p90 | you/kw |
| --- | --- | --- | --- | --- | --- | --- | --- |
| elixir | 0.30% | 0.65% | 0.00% | 0.57% | 30 | 39 | 6.4 |
| mix | 0.72% | 0.66% | 0.00% | 0.42% | 31 | 45 | 13.7 |
| ex_unit | 0.21% | 0.00% | 0.00% | 0.21% | 20 | 37 | 10.8 |
| logger | 0.44% | 0.00% | 0.00% | 0.00% | 23 | 36 | 15.0 |
| ecto | 0.23% | 0.70% | 0.00% | 0.61% | 27 | 40 | 11.1 |
| oban | 0.00% | 1.17% | 0.10% | 0.26% | 24 | 33 | 8.4 |
| plug | 0.29% | 1.15% | 0.00% | 0.72% | 20 | 39 | 8.8 |
| phoenix | 0.07% | 0.36% | 0.05% | 0.36% | 24 | 36 | 15.2 |
| liveview | 0.40% | 0.48% | 0.00% | 0.40% | 26 | 40 | 9.8 |
| realtime | 1.16% | 2.75% | 0.00% | 0.58% | 39 | 30 | 2.7 |
| livebook | 1.01% | 0.05% | 0.00% | 0.67% | 49 | 17 | 0.6 |
| horde | 0.00% | 2.56% | 0.00% | 1.28% | 84 | 42 | 12.1 |
| libcluster | 0.00% | 0.70% | 0.00% | 0.00% | 18 | 38 | 18.2 |
| **median** | **0.29%** | **0.66%** | **0.00%** | **0.42%** | | | |
| **pooled p90** | | | | | **33** | **38** | |
| **pooled p95** | | | | | **47** | **48** | |

## Controls

Measured and excluded from derivation. A rule that survives the reference set
and dies here is a rule worth knowing is contested.

| corpus | 2+causal | semicolon | dash pair | justification | register | comment p90 | doc p90 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| bandit | 0.00% | 4.50% | 0.00% | 2.70% | 10.36% | 54 | 38 |
| thousand_island | 0.53% | 6.91% | 0.00% | 0.53% | 8.51% | 37 | 62 |
| postgrex | 0.47% | 3.53% | 0.00% | 0.71% | 4.47% | 19 | 39 |
| credo | 0.00% | 0.00% | 0.00% | 0.00% | 3.82% | 13 | 25 |
| reactmobile-api-elixir | 0.50% | 9.05% | 1.57% | 1.71% | 14.83% | 39 | 46 |

Bandit and Thousand Island alone would end the `semicolon` rule. Credo alone
would halve both word budgets.

## Every check, version 0.2.0

Measured 2026-12-23 with the scanner of `mix comments` on the SHAs above. The
scanner reads each list entry as a unit, so the set has 24,283 units and
419,674 words. The controls are bandit `06f6dcf`, thousand_island `e92101b`,
postgrex `46a77a5` and credo `e08ab67f`, 2,302 units. A rate is offenses per
hundred units.

| check | pooled | median | highest | controls |
| --- | --- | --- | --- | --- |
| `register` | 7.21% | 7.04% | 8.07% (elixir) | 8.47% |
| `causal_chain` | 0.35% | 0.21% | 0.98% (realtime) | 0.7% |
| `semicolon` | 1.06% | 1.32% | 3.84% (ex_unit) | 5.56% |
| `aside` | 0.0% | 0.0% | 0.0% (realtime) | 0.0% |
| `justification` | 0.54% | 0.49% | 0.99% (horde) | 1.04% |
| `length` | 8.28% | 6.83% | 12.32% (horde) | 9.99% |
| `divider` | 0.04% | 0.0% | 1.97% (horde) | 0.39% |
| `addressee` | 9.01% | 10.88% | 16.95% (libcluster) | 3.48% |
| `marker` | 0.73% | 0.47% | 2.79% (logger) | 0.83% |
| `commented_code` | 0.12% | 0.0% | 0.26% (elixir) | 2.22% |
| `doc_channel` | 1.15% | 0.63% | 3.67% (realtime) | 6.21% |
| `duration_unit` | 0.13% | 0.0% | 2.82% (libcluster) | 0.3% |
| `restatement` | 1.29% | 0.94% | 3.94% (livebook) | 1.04% |
| `suppression` | 0.02% | 0.0% | 0.24% (realtime) | 0.17% |
| `first_person` | 6.98% | 5.53% | 12.94% (livebook) | 6.99% |
| `placeholder` | 0.02% | 0.0% | 0.04% (mix) | 0.04% |
| `provenance` | 0.01% | 0.0% | 0.12% (realtime) | 0.04% |
| `temporal` | 0.92% | 0.99% | 2.79% (logger) | 0.65% |
| `caller` | 0.99% | 0.99% | 2.08% (ex_unit) | 0.48% |
| `narration` | 0.39% | 0.29% | 6.21% (libcluster) | 0.04% |
| `signpost` | 2.23% | 2.13% | 3.63% (livebook) | 1.82% |
| `personification` | 0.52% | 0.47% | 2.2% (realtime) | 1.35% |
| `colon_list` | 0.34% | 0.27% | 0.94% (oban) | 0.96% |
| `vocabulary` | 0.45% | 0.41% | 0.86% (plug) | 0.17% |
| `copula` | 0.11% | 0.0% | 0.43% (phoenix) | 0.09% |
| `participle` | 0.31% | 0.29% | 0.64% (ex_unit) | 0.17% |
| `parallelism` | 0.09% | 0.04% | 0.49% (horde) | 0.04% |
| `idiom` | 0.11% | 0.09% | 0.26% (phoenix_live_view) | 0.04% |
| `filler` | 0.82% | 0.73% | 2.96% (horde) | 1.48% |
| `intensifier` | 0.86% | 0.92% | 1.13% (libcluster) | 0.74% |
| `vague` | 0.64% | 0.62% | 5.65% (libcluster) | 0.61% |
| `emphasis` | 0.15% | 0.0% | 0.34% (ecto) | 0.7% |
| `question` | 0.05% | 0.0% | 0.16% (phoenix_live_view) | 0.09% |
| `symbol` | 0.11% | 0.0% | 1.1% (realtime) | 0.04% |
| `repeated_word` | 0.09% | 0.05% | 0.42% (oban) | 0.04% |
| `language` | 0.0% | 0.0% | 0.0% (realtime) | 0.0% |

The p90 of a comment is 35 words and the p90 of a doc unit is 37, against
budgets of 35 and 40.

Checks with a pooled rate under 0.6% are uncommon in the reference set:
`personification`, `vocabulary`, `colon_list`, `participle`, `emphasis`,
`commented_code`, `symbol`, `idiom`, `copula`, `parallelism`,
`repeated_word`, `question`, `divider`, `placeholder`, `suppression`,
`provenance`, `narration` and `language`.

House policy covers `first_person`, `signpost`, `caller`, `temporal`,
`filler`, `intensifier`, `vague` and `restatement`. The reference set breaks
each of them at 0.6% or more. `restatement` rests on SEL-94-003 section 2.3.

## What each check rests on

**Derived** — near zero across all thirteen, and across the controls too:

| check | reference median | reference max | fleet before |
| --- | --- | --- | --- |
| `aside` | 0.00% | 0.10% (oban) | 4.97% |
| `divider` | 0 | 6 units of 19,588 | 3 |
| `causal_chain` | 0.29% | 1.16% (realtime) | 4.40% |
| `justification` | 0.42% | 1.28% (horde) | 3.88% |

**Derived, contested** — `semicolon`. Median 0.66%, and eleven of thirteen sit
under 2%. Realtime (2.75%) and horde (2.56%) exceed it, and three controls
reach 3.5–6.9%. Fleet ran 13.59%, above every corpus measured, so the rule
earns its place here while resting on thinner ground than the four above.

**Budgets** — `length` takes the pooled p90 of the reference set, rounded up
to the nearest five: 35 words a comment (p90 33), 40 a paragraph (p90 38).
The p95 pair is 47 and 48, so a budget at p95 would permit roughly what the
reference set's most verbose decile writes. The p90 is the stricter reading
and the one fleet takes.

**Policy** — fleet is deliberately stricter than every corpus measured:

| check | reference rate | note |
| --- | --- | --- |
| `register` | 4.02%–8.54% | elixir itself 8.34%. No corpus avoids the lexicon. |
| `addressee` | 0.6–18.2/kw | Splits on genre: applications 0.6–2.7, libraries 5.5–18.2. |
| `marker` | 0–39/1k units | elixir carries 95 markers, phoenix 26, livebook 14. |

`register` is the house rule this whole discipline started from. It has no
support in the reference set and needs none — it is a decision about how
fleet's comments read, and the corpora record only that fleet is alone in it.

`doc_channel` and `duration_unit` come from the NASA C++ coding standards'
comment section rather than from measurement. `commented_code` is universal
lint.

## Re-deriving

The corpora are checkouts under `~/work`, absent from this repo and absent
from CI. Re-measuring means cloning them again, at which point the numbers
above move with upstream. Treat a threshold change as the same kind of work
as the original: measure the whole set, publish the table, then change the
number.
