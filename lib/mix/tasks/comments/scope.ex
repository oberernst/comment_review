defmodule Mix.Tasks.Comments.Scope do
  @moduledoc """
  Finds the code a unit describes.

  A `@moduledoc` describes its module, and a `@doc` describes every clause of
  its function. A comment inside a function describes that function. Any other
  comment describes the definition or attribute that starts on the next line.
  """

  alias Mix.Tasks.Comments.Unit

  @definitions [:def, :defp, :defmacro, :defmacrop, :defguard, :defguardp, :defdelegate]
  @docs [:moduledoc, :doc, :typedoc, :shortdoc]
  @types [:type, :typep, :opaque, :callback, :macrocallback]

  @typep span :: {:module | :definition | :attribute, atom(), pos_integer(), pos_integer()}

  @doc "The modules, definitions and attributes of a syntax tree, with the lines each spans."
  @spec spans(Macro.t()) :: [span()]
  def spans(quoted) do
    {_quoted, spans} = Macro.prewalk(quoted, [], &collect/2)

    Enum.reverse(spans)
  end

  @doc "The source lines `unit` describes, joined into one string without comments and docs."
  @spec code(Unit.t(), [span()], %{pos_integer() => String.t()}, MapSet.t()) :: String.t()
  def code(unit, spans, lines, prose_lines) do
    unit
    |> described(spans)
    |> Enum.flat_map(fn {_kind, _name, first, last} -> Enum.to_list(first..last//1) end)
    |> Enum.reject(&(&1 in prose_lines))
    |> Enum.map_join("\n", &Map.get(lines, &1, ""))
  end

  defp collect({:defmodule, meta, _arguments} = node, acc),
    do: {node, [span(:module, nil, meta, node) | acc]}

  defp collect({kind, meta, [head | _body]} = node, acc) when kind in @definitions do
    {node, [span(:definition, name(head), meta, node) | acc]}
  end

  defp collect({:@, meta, [{name, _meta, [_value]}]} = node, acc) when name not in @docs do
    {node, [span(:attribute, name, meta, node) | acc]}
  end

  defp collect(node, acc), do: {node, acc}

  defp span(kind, name, meta, node), do: {kind, name, meta[:line], last_line(node)}

  defp name({:when, _meta, [head | _guards]}), do: name(head)
  defp name({name, _meta, _arguments}) when is_atom(name), do: name
  defp name(_head), do: nil

  defp last_line(node) do
    {_node, last} = Macro.prewalk(node, 0, &latest/2)

    last
  end

  defp latest({_name, meta, _arguments} = node, last) when is_list(meta) do
    lines = [meta[:line], meta[:end][:line], meta[:closing][:line]]

    {node, Enum.max([last | Enum.filter(lines, &is_integer/1)])}
  end

  defp latest(node, last), do: {node, last}

  defp described(%Unit{attribute: name} = unit, spans) when name in [:moduledoc, :shortdoc] do
    spans
    |> Enum.filter(&match?({:module, _, _, _}, &1))
    |> Enum.filter(&around?(&1, unit))
    |> innermost()
  end

  defp described(%Unit{attribute: nil} = unit, spans) do
    spans
    |> Enum.filter(&match?({:definition, _, _, _}, &1))
    |> Enum.filter(&around?(&1, unit))
    |> innermost()
    |> enclosing_or_next(unit, spans)
  end

  defp described(unit, spans), do: next(unit, spans)

  defp enclosing_or_next([], unit, spans), do: next(unit, spans)
  defp enclosing_or_next(found, _unit, _spans), do: found

  defp next(%Unit{kind: :doc, subject: "@" <> _rest} = unit, spans) do
    spans
    |> Enum.filter(fn {kind, name, first, _last} ->
      kind == :attribute and name in @types and first > unit.last
    end)
    |> Enum.take(1)
  end

  defp next(unit, spans) do
    following =
      Enum.reject(spans, fn {kind, _, first, _} -> kind == :module or first <= unit.last end)

    case Enum.find(following, &match?({:definition, _, _, _}, &1)) do
      nil -> Enum.take(following, 1)
      definition when unit.kind == :doc -> clauses(definition, following)
      _definition -> Enum.take(following, 1)
    end
  end

  defp clauses({_kind, name, _first, _last}, following) do
    Enum.filter(following, &match?({:definition, ^name, _, _}, &1))
  end

  defp around?({_kind, _name, first, last}, unit), do: first <= unit.line and last >= unit.last

  defp innermost([]), do: []
  defp innermost(spans), do: [Enum.max_by(spans, fn {_, _, first, _} -> first end)]
end
