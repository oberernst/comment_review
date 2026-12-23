defmodule Mix.Tasks.Comments.LexiconTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Comments

  @cases [
    personification: [
      flags: [
        "The endpoint answers a 404.",
        "The row carries the org id.",
        "The changeset refuses an empty name.",
        "The pipeline hands the event to the dispatcher.",
        "The registry stays empty.",
        "The table holds one row per device.",
        "The worker knows its region."
      ],
      passes: [
        "Returns `:connection_refused` when the connection refused the frame.",
        "The device that holds the floor transmits.",
        "Called when `answers` is empty."
      ]
    ],
    colon_list: [
      flags: [
        "One line an account bought: the key for the line, its seat count, and its term.",
        "Totals. The outcome of a parse: the rows read, the rows dropped and the reason."
      ],
      passes: [
        "Supported values: `:second`, `:minute`, `:hour`.",
        "Returns the total: a count.",
        "Opens at 10:30, 11:30 and 12:30."
      ]
    ],
    symbol: [
      flags: ["Maps lead → deal.", "Verified ✅ for all rows.", "The device’s total."],
      passes: ["Maps a lead to a deal.", "The `a → b` edge."]
    ],
    vocabulary: [
      flags: [
        "A robust parser.",
        "Leverages the cache.",
        "A comprehensive index.",
        "Seamlessly merges both.",
        "A blazing index.",
        "This underscores the limit."
      ],
      passes: [
        "Words joined by underscores.",
        "Leaves on a graceful shutdown.",
        "The QuickBooks realm id."
      ]
    ],
    temporal: [
      flags: [
        "Currently only one region.",
        "Previously a list.",
        "Unused for now.",
        "When SSO lands, this module validates the token.",
        "Removed in a future release."
      ],
      passes: ["The most recently updated row.", "An eventually consistent read."]
    ],
    provenance: [
      flags: [
        "See AB#3318.",
        "Fixed in PR #42.",
        "Approved by the owner, 2026-12-15.",
        "Author: Riley",
        "Added in this commit.",
        "As requested, the limit is five.",
        "Phase 2 reads the archive."
      ],
      passes: [
        "Deals closed on or after 2024-01-01 UTC.",
        "The CRC-32 checksum.",
        "A `#42` anchor."
      ]
    ],
    caller: [
      flags: ["Used by the exporter.", "Called from the dispatcher."],
      passes: ["Uses the exporter.", "The bytes used per frame."]
    ],
    narration: [
      flags: ["Step 1: load the rows.", "First, load the rows.", "Now, load the rows."],
      passes: ["The first row wins.", "Finally blocks run last."]
    ],
    placeholder: [
      flags: [
        "... existing code ...",
        "The rest of the implementation remains unchanged.",
        "Your logic here.",
        "In a real application this reads the database.",
        "Simplified version for demonstration purposes."
      ],
      passes: ["The placeholder in the query.", "The rest of the file is read."]
    ],
    first_person: [
      flags: [
        "We read the row twice.",
        "Let's read the row.",
        "I read the row.",
        "Reads our row."
      ],
      passes: ["Covers the US and DC.", "Performs no I/O.", "Part I of the header."]
    ],
    signpost: [
      flags: [
        "Note that the row is stale.",
        "It is worth noting the limit.",
        "In summary, one row.",
        "Importantly, one row."
      ],
      passes: ["Writes a note to the deal.", "The overall total."]
    ],
    copula: [
      flags: [
        "The table serves as a queue.",
        "The module acts as a cache.",
        "Boasts two regions."
      ],
      passes: ["The table is a queue.", "The process that serves the request."]
    ],
    participle: [
      flags: [
        "Sorts the rows, ensuring a stable order.",
        "Locks the row, thus preventing a second write.",
        "Merges both, highlighting the overlap."
      ],
      passes: ["Trims the rows, keeping the first.", "Ensuring a stable order takes one sort."]
    ],
    parallelism: [
      flags: [
        "Reads not only rows but also columns.",
        "This is not just a cache.",
        "It isn't a cache, it's a queue.",
        "No polling, no queries."
      ],
      passes: ["Returns no rows."]
    ],
    idiom: [
      flags: [
        "Uses ETS under the hood.",
        "The load-bearing row.",
        "The heavy lifting is in SQL.",
        "The seam between both modules."
      ],
      passes: ["Seamstress records.", "Loads the bearing."]
    ],
    filler: [
      flags: [
        "Sorts in order to merge.",
        "Fails due to the fact that rows are missing.",
        "The worker is able to read.",
        "Utilizes one row."
      ],
      passes: ["Sorts to merge.", "Reads rows in order."]
    ],
    intensifier: [
      flags: [
        "Simply reads the row.",
        "A very long row.",
        "Obviously empty.",
        "Basically a list."
      ],
      passes: ["Every row.", "A simple row."]
    ],
    vague: [
      flags: [
        "Rows, columns, etc.",
        "Probably empty.",
        "Handles rows and so on.",
        "Fails for some reason.",
        "Retries as appropriate."
      ],
      passes: ["Fetches the row.", "The probability of a retry."]
    ],
    emphasis: [
      flags: ["Runs ONLY on the primary.", "IMPORTANT: one row.", "Reads the row!"],
      passes: ["The SQL ALL operator is `ALL`.", "Returns `length!`."]
    ],
    question: [
      flags: ["Why two rows? The first is stale."],
      passes: ["Calls `empty?` first.", "Matches the pattern a?b."]
    ],
    repeated_word: [
      flags: ["Reads the the row."],
      passes: ["Knows that that row had had a total.", "One one-off job."]
    ],
    language: [
      flags: ["Читает строку.", "行を読む。"],
      passes: ["The µ and λ constants.", "Reads the café row."]
    ]
  ]

  defp flagged(sentence) do
    source = "defmodule Example do\n  # #{sentence}\n  defp row, do: 1\nend\n"

    "lib/example.ex"
    |> Comments.review(source)
    |> Enum.map(& &1.check)
  end

  for {check, examples} <- @cases, sentence <- examples[:flags] do
    test "#{check} flags #{inspect(sentence)}" do
      assert unquote(check) in flagged(unquote(sentence))
    end
  end

  for {check, examples} <- @cases, sentence <- examples[:passes] do
    test "#{check} passes #{inspect(sentence)}" do
      refute unquote(check) in flagged(unquote(sentence))
    end
  end

  test "every lexicon has a check with a title" do
    ids = Enum.map(Comments.checks(), & &1.id)

    assert Enum.all?(Keyword.keys(@cases), &(&1 in ids))
  end

  test "the register lexicon passes over inline code and quotations" do
    refute :register in flagged("The `never` flag and the \"no longer\" label.")
  end

  test "the message names the text that matched" do
    source = "# The endpoint answers a 404.\n"

    assert [%{check: :personification, message: message}] = Comments.review("a.exs", source)
    assert message =~ "answers"
  end
end
