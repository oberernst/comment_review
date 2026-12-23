defmodule Mix.Tasks.Comments.StructureTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias Mix.Tasks.Comments

  defp flagged(body) do
    source = "defmodule Example do\n#{body}\nend\n"

    "lib/example.ex"
    |> Comments.review(source)
    |> Enum.map(& &1.check)
  end

  describe "restatement" do
    test "flags a comment repeating the line under it" do
      assert :restatement in flagged("""
               def run(user) do
                 # Send the welcome email to the user
                 send_welcome_email(user)
               end
             """)
    end

    test "flags a comment repeating the line it trails" do
      assert :restatement in flagged(
               "  def next(count), do: increment(count) # increment the count"
             )
    end

    test "flags documentation repeating the name of its function" do
      assert :restatement in flagged("""
               @doc "Gets the active user."
               @spec get_active_user(integer()) :: map()
               def get_active_user(id), do: %{id: id}
             """)
    end

    test "flags a moduledoc repeating the name of its module" do
      source = """
      defmodule Example.OrderLineItems do
        @moduledoc "The order line items."
        def total(count), do: count
      end
      """

      assert [%{check: :restatement, line: 2}] = Comments.review("lib/example.ex", source)
    end

    test "passes a comment adding a fact to the line under it" do
      refute :restatement in flagged("""
               def run(user) do
                 # The provider drops an email sent within a second of signup.
                 send_welcome_email(user)
               end
             """)
    end

    test "passes a single word" do
      refute :restatement in flagged("""
               # Users
               def users(ids), do: ids
             """)
    end
  end

  describe "suppression" do
    test "flags a tool directive without a reason" do
      assert :suppression in flagged("""
               # credo:disable-for-next-line Credo.Check.Refactor.Nesting
               def total(id), do: id
             """)

      assert :suppression in flagged("""
               # sobelow_skip ["SQL.Query"]
               def total(id), do: id
             """)
    end

    test "passes a directive whose comment gives the reason" do
      refute :suppression in flagged("""
               # Every clause binds its values with a parameter.
               # sobelow_skip ["SQL.Query"]
               def total(id), do: id
             """)
    end

    test "passes a directive that ends a suppressed region" do
      refute :suppression in flagged("""
               # coveralls-ignore-stop
               # credo:enable-for-this-file
               def total(id), do: id
             """)
    end

    test "flags a suppression attribute without a comment above it" do
      assert :suppression in flagged("""
               @dialyzer {:nowarn_function, total: 1}
               def total(id), do: id
             """)
    end

    test "passes a suppression attribute with a comment above it" do
      refute :suppression in flagged("""
               # The generated clause returns an opaque term.
               @dialyzer {:nowarn_function, total: 1}
               def total(id), do: id
             """)
    end
  end

  describe "doc_channel" do
    test "passes a directive under its reason" do
      refute :doc_channel in flagged("""
               # Every clause binds its values with a parameter.
               # sobelow_skip ["SQL.Query"]
               def total(id), do: id
             """)
    end
  end

  describe "commented_code" do
    test "flags several commented statements" do
      assert :commented_code in flagged("""
               # total = count(rows)
               # total + 1
               defp total, do: 1
             """)
    end

    test "flags a commented call" do
      assert :commented_code in flagged("""
               # IO.inspect(rows)
               defp total, do: 1
             """)
    end

    test "flags commented markup" do
      assert [%{check: :commented_code}] =
               Comments.review("show.html.heex", ~s(<%!-- <.button>Send</.button> --%>\n))
    end

    test "parses prose without printing its warnings" do
      source = "# the a <|> b operator = one\n"

      assert capture_io(:stderr, fn -> Comments.review("a.exs", source) end) == ""
    end
  end

  describe "divider" do
    test "flags a line of hashes and a drawn rule" do
      assert :divider in flagged("  ##########\n  # Totals\n  ##########\n  defp total, do: 1")
      assert :divider in flagged("  # ── Totals ──────\n  defp total, do: 1")
      assert :divider in flagged("  # ~~~~ Totals\n  defp total, do: 1")
    end
  end

  describe "divider within a sentence" do
    test "passes an operator" do
      refute :divider in flagged("  # The ~~~ operator negates.\n  defp total, do: 1")
    end
  end

  describe "question" do
    test "passes a predicate named in prose" do
      refute :question in flagged("  # Guards the empty? call.\n  defp total, do: 1")
    end
  end
end
