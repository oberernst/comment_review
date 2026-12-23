defmodule Mix.Tasks.Comments.SourceTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Comments
  alias Mix.Tasks.Comments.Source

  defp texts(source), do: Enum.map(units(source), & &1.text)

  defp units(source) do
    "lib/example.ex"
    |> Source.parse(source)
    |> Map.fetch!(:units)
  end

  test "reads a comment trailing code" do
    source = """
    defmodule Example do
      def total, do: 1 # The first total.
    end
    """

    assert [%{kind: :comment, line: 2, text: "The first total.", trailing: true}] = units(source)
  end

  test "leaves a hash inside a string alone" do
    source = ~S'''
    defmodule Example do
      def colour, do: "# TODO"
      def path, do: ~s(a # b)
    end
    '''

    assert units(source) == []
  end

  test "reads documentation under every string delimiter" do
    source = ~S"""
    defmodule Example do
      @moduledoc '''
      The first module.
      '''

      @doc ~S'''
      The second total.
      '''
      def total, do: 1

      @doc ~s(The third total.)
      def other, do: 2

      @shortdoc "The fourth total"
    end
    """

    assert texts(source) == [
             "The first module.",
             "The second total.",
             "The third total.",
             "The fourth total"
           ]
  end

  test "passes over documentation metadata" do
    source = """
    defmodule Example do
      @doc since: "1.2.0"
      @doc false
      def total, do: 1
    end
    """

    assert units(source) == []
  end

  test "splits dashed and numbered lists into units" do
    source = ~S'''
    defmodule Example do
      @moduledoc """
      Totals by device.

      - The open period
        and its counter.
      - The closed period.

      1. The write.
      2. The read.
      """
    end
    '''

    assert texts(source) == [
             "Totals by device.",
             "The open period and its counter.",
             "The closed period.",
             "The write.",
             "The read."
           ]
  end

  test "passes over a table" do
    source = ~S'''
    defmodule Example do
      @moduledoc """
      Totals by device.

      | Name | Total |
      | ---- | ----- |
      """
    end
    '''

    assert texts(source) == ["Totals by device."]
  end

  test "keeps the line of a paragraph holding an interpolation" do
    source = ~S'''
    defmodule Example do
      @limit 5
      @moduledoc """
      Totals.

      At most #{@limit} devices.
      """
    end
    '''

    assert [%{line: 4}, %{line: 6, text: "At most \#{@limit} devices."}] = units(source)
  end

  test "reads template comments in a ~H sigil" do
    source = ~S'''
    defmodule Example do
      def render(assigns) do
        ~H"""
        <%!-- The open period. --%>
        <p>text</p>
        <!-- The closed
             period. -->
        """
      end
    end
    '''

    assert [
             %{kind: :comment, line: 4, last: 4, text: "The open period."},
             %{kind: :comment, line: 6, last: 7, text: "The closed period."}
           ] = units(source)
  end

  test "passes over the definition of a sigil" do
    source = """
    defmodule Example do
      defmacro sigil_H({:<<>>, _meta, [_text]}, _modifiers), do: nil
    end
    """

    assert units(source) == []
  end

  test "reads a .heex template" do
    parsed = Source.parse("lib/show.html.heex", "<p>one</p>\n<%!-- TODO: total. --%>\n")

    assert [%{line: 2, text: "TODO: total."}] = parsed.units
  end

  test "strips inline code and quotations from the prose the lexicons read" do
    source = """
    defmodule Example do
      # The `would` flag and the "never" label.
      defp total, do: 1
    end
    """

    assert [unit] = units(source)
    refute unit.prose =~ "would"
    refute unit.prose =~ "never"
    assert unit.text =~ "would"
  end

  test "names the file whose source fails to parse" do
    assert_raise Mix.Error, ~r{lib/broken\.ex}, fn ->
      Source.parse("lib/broken.ex", "defmodule Example do\n")
    end
  end

  @tag :tmp_dir
  test "a directory is walked for templates", %{tmp_dir: dir} do
    dir
    |> Path.join("show.html.heex")
    |> File.write!("<%!-- TODO: total. --%>\n")

    assert [%{check: :marker}] = Comments.review_paths([dir])
  end
end
