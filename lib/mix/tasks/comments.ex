defmodule Mix.Tasks.Comments do
  use Mix.Task

  alias Mix.Tasks.Comments.Check
  alias Mix.Tasks.Comments.Lexicon
  alias Mix.Tasks.Comments.Offense
  alias Mix.Tasks.Comments.Restatement
  alias Mix.Tasks.Comments.Source
  alias Mix.Tasks.Comments.Unit

  @shortdoc "Reviews comments and documentation against the source conventions"

  @default_paths ~w(lib test config mix.exs)
  @comment_words 35
  @doc_words 40

  @moduledoc """
  Reviews every comment and documentation string under the given roots.

      mix comments
      mix comments lib/my_app

  Roots default to `lib`, `test`, `config` and `mix.exs`. Each offense reports
  a file, a line and the text that matched, and the task exits non-zero when it
  finds any.

  A unit is one run of `#` lines, one comment trailing code, one template
  comment, or one paragraph or list entry of a `@moduledoc`, `@doc`,
  `@typedoc` or `@shortdoc` string. Indented samples, fenced blocks, tables and
  `iex>` lines are skipped.

  `docs/swe-061.md` maps each check to its source, and
  `docs/comment-corpora.md` records the rate of each check in 13 reference
  corpora. `checks/0` lists the checks.
  """

  @causal ~r/(,\s+so\b|\bbecause\b|\bwhich is why\b|\bso that\b|\btherefore\b|\bhence\b)/i
  @rule "(?:-{3,}|={3,}|\\*{3,}|_{3,}|~{3,}|\\+{3,}|[#]{3,}|[─━═]{2,})"
  @divider Regex.compile!("^#{@rule}|#{@rule}$", "u")
  @sentence ~r/(?<=[.!?])\s+(?=[A-Z`*"'(])/
  @code_token ~r/(\|>|->|\bdefp?\b|=)/
  @definition ~r/^(@doc\b|@spec\b|def\s|defdelegate\s)/
  @directive ~r/^(credo:|sobelow_skip|coveralls-ignore|dialyzer)/
  @resumption ~r/^(credo:enable|coveralls-ignore-stop)/
  @suppression ~r/^@(dialyzer|sobelow_skip)\b/
  @call ~r/^[\w.]+[!?]?\(.*\)$/
  @markup ~r/^<\/?[a-z.:%]/i
  @attribute ~r/^@([a-z_]+)\s+(?:\d|:timer\.)/
  @durations ~w(interval timeout period cooldown backoff retention delay ttl)
  @units ~w(ns us ms s min h d nanoseconds microseconds milliseconds seconds minutes hours days weeks months)

  @checks [
    %Check{id: :register, title: "states the present positively"},
    %Check{id: :causal_chain, title: "one causal connective per unit"},
    %Check{id: :semicolon, title: "clauses stand as sentences"},
    %Check{id: :aside, title: "one em dash per sentence"},
    %Check{id: :justification, title: "states the mechanism, leaving the defence"},
    %Check{id: :length, title: "a unit stays inside its word budget"},
    %Check{id: :divider, title: "structure comes from the code"},
    %Check{id: :addressee, title: "a comment addresses nobody"},
    %Check{id: :marker, title: "work lives in the tracker"},
    %Check{id: :commented_code, title: "the comment marker carries prose"},
    %Check{id: :doc_channel, title: "documentation belongs in @doc"},
    %Check{id: :duration_unit, title: "a duration attribute names its unit"},
    %Check{id: :restatement, title: "a comment adds to the code"},
    %Check{id: :suppression, title: "a suppressed check states its reason"},
    %Check{id: :first_person, title: "the first person is absent"},
    %Check{id: :placeholder, title: "the source has no elided or stand-in code"},
    %Check{id: :provenance, title: "history lives in the commit log"},
    %Check{id: :temporal, title: "a comment states what holds in the present"},
    %Check{id: :caller, title: "a definition is described without its callers"},
    %Check{id: :narration, title: "steps are left to the code"},
    %Check{id: :signpost, title: "a sentence opens with its fact"},
    %Check{id: :personification, title: "verbs describe code literally"},
    %Check{id: :colon_list, title: "a sentence has a subject and a verb"},
    %Check{id: :vocabulary, title: "plain words replace inflated ones"},
    %Check{id: :copula, title: "\"is\" replaces \"serves as\""},
    %Check{id: :participle, title: "a consequence is a separate sentence"},
    %Check{id: :parallelism, title: "a statement omits what is ruled out"},
    %Check{id: :idiom, title: "literal words replace idioms"},
    %Check{id: :filler, title: "phrases are cut to their shortest form"},
    %Check{id: :intensifier, title: "intensifiers are left out"},
    %Check{id: :vague, title: "a comment is specific and certain"},
    %Check{id: :emphasis, title: "capitals and exclamation marks are left out"},
    %Check{id: :question, title: "a comment is a statement"},
    %Check{id: :symbol, title: "words replace arrows, pictographs and typographic marks"},
    %Check{id: :repeated_word, title: "a word is written once"},
    %Check{id: :language, title: "comments are written in English"}
  ]

  @impl Mix.Task
  @spec run([String.t()]) :: :ok
  def run(argv) do
    roots = roots(argv)
    exclude = excluded()
    offenses = review_paths(roots, exclude)

    report(offenses, roots)
  end

  defp excluded do
    config = Mix.Project.config()
    options = Keyword.get(config, :comments, [])

    Keyword.get(options, :exclude, [])
  end

  defp roots([]), do: @default_paths
  defp roots(argv), do: argv

  @doc "The conventions this task reports on."
  @spec checks() :: [Check.t()]
  def checks, do: @checks

  @doc """
  Every offense in the sources under `roots`.

  A root names a file or a directory, and a directory is walked for `.ex`,
  `.exs` and `.heex` sources. A file listed in `exclude` is skipped. The task reads that
  list from `comments: [exclude: [...]]` in the project config.
  """
  @spec review_paths([String.t()], [String.t()]) :: [Offense.t()]
  def review_paths(roots, exclude \\ []) do
    skipped = MapSet.new(exclude, &Path.expand/1)

    roots
    |> Enum.flat_map(&sources/1)
    |> Enum.uniq()
    |> Enum.reject(&MapSet.member?(skipped, Path.expand(&1)))
    |> Enum.flat_map(&review_file/1)
  end

  @doc "Every offense in one file's `source`, ordered by line."
  @spec review(String.t(), String.t()) :: [Offense.t()]
  def review(file, source) do
    parsed = Source.parse(file, source)
    prose = Enum.flat_map(parsed.units, &prose_offenses(file, &1))
    durations = duration_offenses(file, parsed.attributes)
    suppressions = suppression_offenses(file, parsed)

    prose
    |> Enum.concat(durations)
    |> Enum.concat(suppressions)
    |> Enum.sort_by(& &1.line)
  end

  defp sources(root) do
    cond do
      String.ends_with?(root, ".ex") -> [root]
      String.ends_with?(root, ".exs") -> [root]
      String.ends_with?(root, ".heex") -> [root]
      true -> walk(root)
    end
  end

  defp walk(root) do
    ~w(**/*.ex **/*.exs **/*.heex)
    |> Enum.flat_map(fn pattern -> expand(root, pattern) end)
    |> Enum.sort()
  end

  defp expand(root, pattern) do
    root
    |> Path.join(pattern)
    |> Path.wildcard()
  end

  defp review_file(path) do
    source = File.read!(path)

    review(path, source)
  end

  defp prose_offenses(file, unit) do
    [
      lexical(file, unit),
      causal_chain(file, unit),
      semicolon(file, unit),
      aside(file, unit),
      length_budget(file, unit),
      divider(file, unit),
      commented_code(file, unit),
      restatement(file, unit),
      suppression(file, unit),
      doc_channel(file, unit)
    ]
    |> Enum.concat()
  end

  defp lexical(file, unit) do
    unit
    |> Lexicon.matches()
    |> Enum.map(fn {check, message} -> offense(file, unit, check, message) end)
  end

  defp causal_chain(file, unit) do
    found = Regex.scan(@causal, unit.prose)

    count = length(found)

    (count >= 2)
    |> when_true(file, unit, :causal_chain, "#{count} causal connectives")
  end

  defp semicolon(file, unit) do
    unit.prose
    |> String.contains?(";")
    |> when_true(file, unit, :semicolon, "clauses joined by a semicolon")
  end

  defp aside(file, unit) do
    @sentence
    |> Regex.split(unit.prose)
    |> Enum.any?(&dashed?/1)
    |> when_true(file, unit, :aside, "a pair of em dashes inside one sentence")
  end

  defp dashed?(sentence) do
    parts = String.split(sentence, "—")

    length(parts) >= 3
  end

  defp length_budget(file, unit) do
    budget = budget(unit.kind)
    words = String.split(unit.text)
    count = length(words)

    (count > budget)
    |> when_true(file, unit, :length, "#{count} words against a budget of #{budget}")
  end

  defp budget(:comment), do: @comment_words
  defp budget(:doc), do: @doc_words

  defp divider(file, %Unit{kind: :comment} = unit) do
    unit.lines
    |> Enum.any?(&(&1 =~ @divider))
    |> when_true(file, unit, :divider, "a section divider")
  end

  defp divider(_file, _unit), do: []

  defp commented_code(file, %Unit{kind: :comment} = unit) do
    unit.lines
    |> Enum.join("\n")
    |> code?()
    |> when_true(file, unit, :commented_code, "code behind a comment marker")
  end

  defp commented_code(_file, _unit), do: []

  # Prose can parse as Elixir, so a unit counts as code when it also contains an
  # operator or is one complete call.
  defp code?(text) do
    text =~ @markup or ((text =~ @code_token or text =~ @call) and parses?(text))
  end

  defp parses?(text) do
    case Code.string_to_quoted(text, emit_warnings: false) do
      {:ok, _quoted} -> true
      {:error, _reason} -> false
    end
  end

  defp doc_channel(file, %Unit{kind: :comment, trailing: false, subject: <<_, _::binary>>} = unit) do
    (unit.subject =~ @definition and not directed?(unit))
    |> when_true(file, unit, :doc_channel, "documentation above a public definition")
  end

  defp doc_channel(_file, _unit), do: []

  defp directed?(unit), do: Enum.any?(unit.lines, &(&1 =~ @directive))

  defp restatement(file, unit) do
    unit
    |> Restatement.restates?()
    |> when_true(file, unit, :restatement, "every word is in the code it describes")
  end

  defp suppression(file, %Unit{kind: :comment} = unit) do
    {directives, reasons} = Enum.split_with(unit.lines, &(&1 =~ @directive))
    unexplained = Enum.reject(directives, &(&1 =~ @resumption))

    (unexplained != [] and reasons == [])
    |> when_true(file, unit, :suppression, "a suppressed check without its reason")
  end

  defp suppression(_file, _unit), do: []

  defp suppression_offenses(file, parsed) do
    explained = MapSet.new(parsed.units, & &1.last)

    parsed.attributes
    |> Enum.filter(fn {_number, text} -> text =~ @suppression end)
    |> Enum.reject(fn {number, _text} -> (number - 1) in explained end)
    |> Enum.map(fn {number, text} ->
      attribute_offense(file, number, text, :suppression, "a suppressed check without its reason")
    end)
  end

  defp duration_offenses(file, attributes) do
    attributes
    |> Enum.filter(&unitless?/1)
    |> Enum.map(fn {number, text} ->
      attribute_offense(
        file,
        number,
        text,
        :duration_unit,
        "a duration attribute whose name omits its unit"
      )
    end)
  end

  defp unitless?({_number, text}) do
    case Regex.run(@attribute, text, capture: :all_but_first) do
      [name] -> duration?(name) and not united?(name)
      nil -> false
    end
  end

  defp duration?(name) do
    segments = String.split(name, "_")

    Enum.any?(@durations, &(&1 in segments))
  end

  defp united?(name), do: Enum.any?(@units, &String.ends_with?(name, "_" <> &1))

  defp attribute_offense(file, number, text, check, message) do
    %Offense{
      file: file,
      line: number,
      check: check,
      message: message,
      excerpt: text
    }
  end

  defp when_true(false, _file, _unit, _check, _message), do: []

  defp when_true(true, file, unit, check, message) do
    [offense(file, unit, check, message)]
  end

  defp offense(file, unit, check, message) do
    %Offense{file: file, line: unit.line, check: check, message: message, excerpt: excerpt(unit)}
  end

  defp excerpt(unit) do
    unit.text
    |> String.slice(0, 88)
    |> String.trim()
  end

  defp report([], roots) do
    joined = Enum.join(roots, ", ")

    Mix.shell().info([:green, "comments: clean — ", :reset, joined])
  end

  defp report(offenses, _roots) do
    grouped = Enum.group_by(offenses, & &1.check)
    width = column(offenses)

    Mix.shell().info("")

    @checks
    |> Enum.each(fn check -> section(check, grouped, width) end)

    total = length(offenses)
    files = Enum.uniq_by(offenses, & &1.file)

    Mix.raise("#{total} offenses in #{length(files)} files")
  end

  defp section(check, grouped, width) do
    case Map.get(grouped, check.id) do
      nil -> :ok
      found -> print_section(check, found, width)
    end
  end

  defp print_section(check, found, width) do
    Mix.shell().info([
      :yellow,
      "#{check.id} (#{length(found)})  ",
      :reset,
      :faint,
      check.title,
      :reset
    ])

    Enum.each(found, fn offense -> print_offense(offense, width) end)
    Mix.shell().info("")
  end

  defp print_offense(offense, width) do
    site = "#{offense.file}:#{offense.line}"
    padded = String.pad_trailing(site, width)

    Mix.shell().info(["  ", padded, "  ", offense.message, "  ", :faint, offense.excerpt, :reset])
  end

  defp column(offenses) do
    offenses
    |> Enum.map(&site_width/1)
    |> Enum.max()
  end

  defp site_width(offense) do
    site = "#{offense.file}:#{offense.line}"

    String.length(site)
  end
end
