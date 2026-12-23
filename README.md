# comment_review

`mix comments` reviews every comment and documentation string in an Elixir project against conventions anchored on NASA SWE-061:

> "Comments: An English description in the code that explains the logic of the code. (Quality code is usually self-documenting by default.) The use of quality commenting gives quality code better maintainability and easier understandability."
>
> [NASA Software Engineering Handbook, SWE-061, revision C](https://swehb.nasa.gov/display/SWEHBVC/SWE-061+-+Coding+Standards)

SWE-061 covers a whole coding standard, and this tool covers its comment clause. [docs/swe-061.md](docs/swe-061.md) lists the clauses, the check for each, and the parts that need another tool or a reviewer.

## Install

```elixir
def deps do
  [
    {:comment_review, github: "oberernst/comment_review", tag: "v0.2.1", only: [:dev, :test], runtime: false}
  ]
end
```

## Use

```sh
mix comments                  # lib, test, config, mix.exs
mix comments lib/my_app/voice # any files or directories
```

Each offense prints its file, line, matched text and an excerpt. The task exits non-zero when it finds any, so it can sit in a `verify` alias or a CI step.

To skip files, list them in the project config:

```elixir
def project do
  [
    # ...
    comments: [exclude: ["test/support/fixture.exs"]]
  ]
end
```

A comment run that includes a tool directive (`credo:`, `sobelow_skip`, `coveralls-ignore`, `dialyzer`) may sit above a definition. The same run gives the reason for the suppression.

## Units

A unit is one of:

- a run of `#` lines
- a comment trailing code on the same line
- a `<%!-- --%>` or `<!-- -->` comment in a `.heex` file or a `~H` sigil
- a paragraph or list entry of a `@moduledoc`, `@doc`, `@typedoc` or `@shortdoc` string

Indented samples, fenced blocks, tables and `iex>` lines are skipped. The word checks also skip inline code and quoted text.

## Checks

### Content

| Check | Reports |
|---|---|
| `restatement` | a unit whose every word is in the code it describes |
| `suppression` | a Credo, Sobelow, Dialyzer or coverage suppression without a reason |
| `commented_code` | code or markup behind a comment marker |
| `placeholder` | elided code ("rest of the code remains") and stand-in implementations |
| `marker` | `TODO`, `FIXME`, `XXX`, `HACK`, `KLUDGE`, `OPTIMIZE`, `TBD`, `TBC`, `WIP`, `NOCOMMIT` |
| `provenance` | tracker references, approvals with a date, authors, plan phases |
| `temporal` | "currently", "previously", "for now", "in a future release" |
| `caller` | "used by", "called from" |
| `doc_channel` | documentation in a comment above a public definition |
| `duration_unit` | a duration attribute whose name omits its unit (`_ms`, `_s`, `_seconds`, `_days`, …) |
| `language` | prose outside English scripts |

### Register

| Check | Reports |
|---|---|
| `register` | counterfactual, negated definition, prohibition, analogy, comparison to a sibling module, reference to a prior implementation |
| `justification` | the vocabulary of design defence ("deliberately", "by design", "the reason") |
| `addressee` | the second person |
| `first_person` | "we", "our", "let's", "I" |
| `signpost` | "note that", "it is worth noting", "in summary" |
| `narration` | "Step 1", "First,", "Finally," |
| `question` | a question |
| `emphasis` | shouted words and exclamation marks |
| `idiom` | "under the hood", "load-bearing", "for free", "seam" |

### Generated prose

| Check | Reports |
|---|---|
| `personification` | code cast as a person ("answers", "carries", "refuses", "hands", "holds", "knows") |
| `colon_list` | a label, a colon and a list in place of a sentence |
| `vocabulary` | "robust", "leverage", "comprehensive", "seamless", "powerful" |
| `copula` | "serves as", "acts as", "boasts" |
| `participle` | a trailing ", ensuring …" or ", allowing …" |
| `parallelism` | "not only", "not just", "isn't X, it's Y", "no X, no Y" |
| `symbol` | arrows, pictographs, curly quotes |

`personification` lets "carries" and "holds" pass when the code the unit describes uses that verb. The code of a `@moduledoc` is its module, the code of a `@doc` is its function, and the code of a comment is the function around it or the definition under it.

### Sentence

| Check | Reports |
|---|---|
| `length` | a comment past 35 words, a doc paragraph past 40 |
| `causal_chain` | a second causal connective in one unit |
| `semicolon` | clauses joined by a semicolon |
| `aside` | a pair of em dashes inside one sentence |
| `divider` | a section divider |
| `filler` | "in order to", "the fact that", "is able to" |
| `intensifier` | "simply", "very", "obviously", "basically" |
| `vague` | "etc", "and so on", "probably", "for some reason" |
| `repeated_word` | "the the" |

[docs/comment-corpora.md](docs/comment-corpora.md) records the rate of every check in 13 reference corpora, with their SHAs.
