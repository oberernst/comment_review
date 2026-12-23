defmodule Mix.Tasks.Comments.Restatement do
  @moduledoc """
  Detects a unit whose every word appears in the code it describes.

  SEL-94-003, the NASA C style guide, sets the rule in section 2.3. "Do not
  paraphrase the code." Words are compared by stem, after identifiers are split
  at underscores and capitals.
  """

  alias Mix.Tasks.Comments.Unit

  @shortest 2
  @longest 12

  @stopwords MapSet.new(~w(
    a an the this that these those of for to from in into on onto by with and or
    is are be as at it its all each every any given new current
    get gets return returns fetch fetches function module struct schema
    def defp defmacro defmacrop defguard defdelegate defmodule do end
  ))

  @doc "True when `unit` adds no word to its subject."
  @spec restates?(Unit.t()) :: boolean()
  def restates?(%Unit{subject: subject}) when subject in [nil, ""], do: false

  def restates?(unit) do
    words = stems(unit.text)
    count = length(words)
    code = MapSet.new(stems(unit.subject))

    count in @shortest..@longest and Enum.all?(words, &(&1 in code))
  end

  defp stems(text) do
    text
    |> String.replace(~r/([a-z0-9])([A-Z])/, "\\1 \\2")
    |> String.downcase()
    |> words()
    |> Enum.reject(&(&1 in @stopwords))
    |> Enum.map(&stem/1)
  end

  defp words(text) do
    ~r/[[:alnum:]]+/u
    |> Regex.scan(text)
    |> List.flatten()
  end

  defp stem(word) when byte_size(word) > 4 do
    word
    |> String.replace(~r/(ing|ed|es|s)$/, "")
    |> String.replace(~r/e$/, "")
  end

  defp stem(word), do: String.replace(word, ~r/s$/, "")
end
