defmodule Mix.Tasks.Comments.Source do
  @moduledoc """
  Splits one file into the units a review reads.

  Elixir's parser locates the comments, the documentation strings and the `~H`
  templates of an `.ex` or `.exs` file. A `.heex` file is one template.
  """

  alias Mix.Tasks.Comments.Scope
  alias Mix.Tasks.Comments.Unit

  @enforce_keys [:units]
  defstruct [:units, attributes: []]

  @type t :: %__MODULE__{
          units: [Unit.t()],
          attributes: [{pos_integer(), String.t()}]
        }

  @docs [:moduledoc, :doc, :typedoc, :shortdoc]
  @heredocs [~s("""), "'''"]
  @list_entry ~r/^(?:[*+-]|\d+[.)])\s+/
  @definition ~r/^(?:def|defp|defmacro|defmacrop|defguard|defdelegate|defmodule|@type|@typep|@opaque|@callback|@macrocallback)\b/
  @template_comment ~r/<%!--(.*?)--%>|<!--(.*?)-->/s

  @doc "Parses `source`, naming `file` in the error raised for invalid syntax."
  @spec parse(String.t(), String.t()) :: t()
  def parse(file, source) do
    case Path.extname(file) do
      ".heex" -> %__MODULE__{units: template(source, 1)}
      _elixir -> elixir(file, source)
    end
  end

  defp elixir(file, source) do
    lines = numbered(source)
    {quoted, comments} = quoted(file, source)
    {_quoted, nodes} = Macro.prewalk(quoted, [], &collect/2)
    grouped = Enum.group_by(nodes, &elem(&1, 0), &Tuple.delete_at(&1, 0))

    docs = grouped |> Map.get(:doc, []) |> Enum.flat_map(&doc_units(&1, lines))
    templates = grouped |> Map.get(:template, []) |> Enum.flat_map(&template_units(&1, lines))
    comments = comment_units(comments, lines)

    units =
      (docs ++ templates ++ comments)
      |> Enum.sort_by(& &1.line)
      |> scoped(Scope.spans(quoted), lines, prose_lines(grouped, comments, lines))

    attributes =
      grouped
      |> Map.get(:attribute, [])
      |> Enum.map(fn {number} -> {number, trimmed(lines, number)} end)
      |> Enum.sort()

    %__MODULE__{units: units, attributes: attributes}
  end

  defp scoped(units, spans, lines, prose_lines) do
    Enum.map(units, fn unit -> %{unit | code: Scope.code(unit, spans, lines, prose_lines)} end)
  end

  defp prose_lines(grouped, comments, lines) do
    leading = for unit <- comments, not unit.trailing, number <- unit.line..unit.last, do: number

    documented =
      for {_name, line, delimiter, content} <- Map.get(grouped, :doc, []),
          {number, _raw} <- [{line, ""} | body(line, delimiter, content, lines)],
          do: number

    MapSet.new(leading ++ documented)
  end

  defp quoted(file, source) do
    options = [
      file: file,
      columns: true,
      token_metadata: true,
      unescape: false,
      emit_warnings: false,
      literal_encoder: &literal/2
    ]

    case Code.string_to_quoted_with_comments(source, options) do
      {:ok, quoted, comments} ->
        {quoted, comments}

      {:error, {meta, _message, _token}} ->
        Mix.raise("comments: #{file}:#{meta[:line]} fails to parse")
    end
  end

  defp literal(value, meta), do: {:ok, {:__block__, meta, [value]}}

  defp numbered(source) do
    source
    |> String.split("\n")
    |> Enum.with_index(1)
    |> Map.new(fn {text, number} -> {number, text} end)
  end

  defp trimmed(lines, number) do
    lines
    |> Map.get(number, "")
    |> String.trim()
  end

  defp collect({:@, meta, [{name, _meta, [argument]}]} = node, acc) when name in @docs do
    case string(argument) do
      {line, delimiter, content} -> {node, [{:doc, name, line, delimiter, content} | acc]}
      nil -> {node, [{:attribute, meta[:line]} | acc]}
    end
  end

  defp collect({:@, meta, [{_name, _meta, [_argument]}]} = node, acc) do
    {node, [{:attribute, meta[:line]} | acc]}
  end

  defp collect({:sigil_H, _meta, _arguments} = node, acc) do
    case string(node) do
      {line, delimiter, content} -> {node, [{:template, line, delimiter, content} | acc]}
      nil -> {node, acc}
    end
  end

  defp collect(node, acc), do: {node, acc}

  defp string({:__block__, meta, [content]}) when is_binary(content) do
    {meta[:line], meta[:delimiter], content}
  end

  defp string({:__block__, meta, [[_ | _] = content]}) do
    if meta[:delimiter], do: {meta[:line], meta[:delimiter], List.to_string(content)}
  end

  defp string({:<<>>, meta, parts}), do: {meta[:line], meta[:delimiter], joined(parts)}

  defp string({sigil, meta, [{:<<>>, _meta, parts}, _modifiers]})
       when sigil in [:sigil_S, :sigil_s, :sigil_H] do
    if meta[:delimiter], do: {meta[:line], meta[:delimiter], joined(parts)}
  end

  defp string(_argument), do: nil

  defp joined(parts) do
    Enum.map_join(parts, fn part -> if is_binary(part), do: part, else: "`_`" end)
  end

  # Source lines keep an interpolation as written, so a heredoc is read from
  # them and every paragraph keeps its line number.
  defp body(line, delimiter, _content, lines) when delimiter in @heredocs do
    (line + 1)
    |> Stream.iterate(&(&1 + 1))
    |> Stream.map(fn number -> {number, Map.fetch!(lines, number)} end)
    |> Enum.take_while(fn {_number, raw} -> not closing?(raw, delimiter) end)
  end

  defp body(line, _delimiter, content, _lines) do
    content
    |> String.split("\n")
    |> Enum.with_index(line)
    |> Enum.map(fn {raw, number} -> {number, raw} end)
  end

  defp closing?(raw, delimiter) do
    raw
    |> String.trim_leading()
    |> String.starts_with?(delimiter)
  end

  defp template_units({line, delimiter, content}, lines) do
    numbered = body(line, delimiter, content, lines)
    text = Enum.map_join(numbered, "\n", fn {_number, raw} -> raw end)

    case numbered do
      [] -> []
      [{first, _raw} | _rest] -> template(text, first)
    end
  end

  defp template(text, first) do
    @template_comment
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn indexes -> template_unit(text, first, List.last(indexes)) end)
    |> Enum.reject(&(&1.text == ""))
  end

  defp template_unit(text, first, {start, length}) do
    before = binary_part(text, 0, start)
    offset = first + newlines(before)

    numbered =
      text
      |> binary_part(start, length)
      |> String.split("\n")
      |> Enum.with_index(offset)
      |> Enum.map(fn {raw, number} -> {number, String.trim(raw)} end)

    case Enum.reject(numbered, fn {_number, line} -> line == "" end) do
      [] -> Unit.new(:comment, [{offset, ""}])
      written -> Unit.new(:comment, written)
    end
  end

  defp newlines(text) do
    text
    |> String.graphemes()
    |> Enum.count(&(&1 == "\n"))
  end

  defp comment_units(comments, lines) do
    {trailing, leading} =
      comments
      |> Enum.reject(&String.starts_with?(&1.text, "#!"))
      |> Enum.split_with(&trailing?(&1, lines))

    Enum.map(trailing, &trailing_unit(&1, lines)) ++ leading_units(leading, lines)
  end

  defp trailing?(comment, lines) do
    not String.starts_with?(trimmed(lines, comment.line), "#")
  end

  defp trailing_unit(comment, lines) do
    subject =
      lines
      |> Map.fetch!(comment.line)
      |> String.slice(0, comment.column - 1)
      |> String.trim()

    Unit.new(:comment, [{comment.line, uncommented(comment.text)}],
      trailing: true,
      subject: subject
    )
  end

  defp leading_units(comments, lines) do
    comments
    |> Enum.chunk_while([], &adjoin/2, &flush/1)
    |> Enum.map(fn run -> leading_unit(run, lines) end)
  end

  defp adjoin(comment, []), do: {:cont, [comment]}

  defp adjoin(%{line: line} = comment, [%{line: previous} | _rest] = run)
       when line == previous + 1,
       do: {:cont, [comment | run]}

  defp adjoin(comment, run), do: {:cont, Enum.reverse(run), [comment]}

  defp flush([]), do: {:cont, []}
  defp flush(run), do: {:cont, Enum.reverse(run), []}

  defp leading_unit(run, lines) do
    last = List.last(run).line
    numbered = Enum.map(run, fn comment -> {comment.line, uncommented(comment.text)} end)

    Unit.new(:comment, numbered, subject: trimmed(lines, last + 1))
  end

  # A line of hashes is a divider and keeps its marks.
  defp uncommented(text) do
    case String.trim_leading(text, "#") do
      "" -> String.replace_prefix(text, "#", "")
      rest -> String.trim(rest)
    end
  end

  defp doc_units({name, line, delimiter, content}, lines) do
    numbered = body(line, delimiter, content, lines)
    {last, _raw} = List.last(numbered, {line, ""})
    subject = subject(name, line, last, lines)

    numbered
    |> Enum.reduce(%{fenced: false, margin: nil, listed: false, open: [], done: []}, &classify/2)
    |> close()
    |> Map.fetch!(:done)
    |> Enum.reverse()
    |> Enum.map(fn paragraph -> Unit.new(:doc, paragraph, subject: subject, attribute: name) end)
  end

  defp subject(name, line, _last, lines) when name in [:moduledoc, :shortdoc] do
    line..1//-1
    |> Stream.map(&trimmed(lines, &1))
    |> Enum.find(&String.starts_with?(&1, "defmodule"))
  end

  # Specs, attributes and blank lines may sit between a docstring and the
  # definition it documents.
  defp subject(_name, _line, last, lines) do
    (last + 1)..(last + 20)
    |> Stream.map(&trimmed(lines, &1))
    |> Enum.find(&(&1 =~ @definition))
  end

  defp classify({_number, raw} = line, acc) do
    text = String.trim(raw)

    cond do
      String.starts_with?(text, "```") -> %{close(acc) | fenced: not acc.fenced}
      acc.fenced -> acc
      separator?(text) -> %{close(acc) | listed: acc.listed and text == ""}
      sample?(raw, acc) -> close(acc)
      text =~ @list_entry -> entry(line, text, acc)
      true -> written(line, text, acc)
    end
  end

  defp entry({number, raw}, text, acc) do
    closed = close(acc)
    entry = String.replace(text, @list_entry, "")

    %{closed | open: [{number, entry}], listed: true, margin: margin(acc, raw)}
  end

  defp written({number, raw}, text, acc) do
    %{acc | open: [{number, unquoted(text)} | acc.open], margin: margin(acc, raw)}
  end

  defp close(%{open: []} = acc), do: acc
  defp close(acc), do: %{acc | open: [], done: [Enum.reverse(acc.open) | acc.done]}

  defp margin(%{margin: nil}, raw), do: indent(raw)
  defp margin(%{margin: margin}, _raw), do: margin

  defp indent(raw) do
    trimmed = String.trim_leading(raw)

    String.length(raw) - String.length(trimmed)
  end

  defp sample?(_raw, %{margin: nil}), do: false
  defp sample?(_raw, %{listed: true}), do: false
  defp sample?(raw, %{margin: margin}), do: indent(raw) >= margin + 4

  defp unquoted(text), do: String.replace(text, ~r/^>\s?/, "")

  # A blank line, a heading, a table row and an `iex>` prompt each end a
  # paragraph.
  defp separator?(""), do: true
  defp separator?(">"), do: true

  defp separator?(text) do
    Enum.any?(~w(iex> iex( ...> ...( # | > [), &String.starts_with?(text, &1)) and
      not quoted_prose?(text) and not linked?(text)
  end

  defp quoted_prose?(text), do: text =~ ~r/^>\s+[^#\s]/

  defp linked?(text), do: text =~ ~r/^\[[^\]]+\](?!:)/
end
