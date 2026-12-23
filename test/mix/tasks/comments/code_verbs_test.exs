defmodule Mix.Tasks.Comments.CodeVerbsTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Comments

  defp flagged(source) do
    "lib/example.ex"
    |> Comments.review(source)
    |> Enum.filter(&(&1.check == :personification))
    |> Enum.map(& &1.line)
  end

  test "passes a verb the documented function names" do
    source = """
    defmodule Example do
      @doc "A lease holds the row until it expires."
      @spec hold_row(integer()) :: :ok
      def hold_row(_id), do: :ok

      @doc "Each frame carries its sequence."
      def frame(row) do
        carry(row)
      end
    end
    """

    assert flagged(source) == []
  end

  test "reads inflected and joined forms of the verb" do
    source = """
    defmodule Example do
      @doc "The channel holds one speaker."
      def speaker(%{floor_holder: id}), do: id

      @doc "The channel holds one floor."
      def floor(state), do: state.heldFloor
    end
    """

    assert flagged(source) == []
  end

  test "flags the verb when another function names it" do
    source = """
    defmodule Example do
      @doc "The table holds one row per device."
      def rows(table), do: table

      def hold(id), do: id
    end
    """

    assert flagged(source) == [2]
  end

  test "flags the verb when the code names the other one" do
    source = """
    defmodule Example do
      @doc "The frame carries one row."
      def hold(id), do: id
    end
    """

    assert flagged(source) == [2]
  end

  test "flags the verb when a comment or docstring alone names it" do
    source = """
    defmodule Example do
      @moduledoc "The module holds rows."

      # A hold is one row.
      def rows(table), do: table
    end
    """

    assert flagged(source) == [2]
  end

  test "reads the module for a moduledoc" do
    source = """
    defmodule Example do
      @moduledoc "The registry holds one lease per device."

      def rows(table), do: table
      def hold(id), do: id
    end
    """

    assert flagged(source) == []
  end

  test "reads the enclosing function for a comment in its body" do
    source = """
    defmodule Example do
      def hold(id) do
        # The lease holds until the timer fires.
        run(id)
      end

      def rows(id) do
        # The row holds a total.
        run(id)
      end
    end
    """

    assert flagged(source) == [8]
  end

  test "reads the type and the callback under their documentation" do
    source = """
    defmodule Example do
      @typedoc "The state holds one row."
      @type state :: %{row: term()}

      @doc "The lease holds one row."
      @callback hold(term()) :: :ok

      def hold(id), do: id
    end
    """

    assert flagged(source) == [2]
  end

  test "keeps the other verbs banned" do
    source = """
    defmodule Example do
      @doc "The hold answers the caller."
      def hold(answers), do: answers
    end
    """

    assert flagged(source) == [2]
  end
end
