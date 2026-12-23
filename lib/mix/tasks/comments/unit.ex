defmodule Mix.Tasks.Comments.Unit do
  @moduledoc """
  A unit is one run of `#` lines, one comment trailing code, one template
  comment, or one paragraph or list entry of a documentation string.

  `text` joins the lines of the unit. `prose` is the text without inline code
  and quotations, and the lexicons read it.

  `subject` is the source line the unit describes, and `code` is all the code it
  describes. `attribute` names the attribute that contains the unit.
  """

  @enforce_keys [:kind, :line, :last, :text]
  defstruct [
    :kind,
    :line,
    :last,
    :text,
    :subject,
    :attribute,
    prose: "",
    code: "",
    lines: [],
    trailing: false
  ]

  @type t :: %__MODULE__{
          kind: :comment | :doc,
          line: pos_integer(),
          last: pos_integer(),
          text: String.t(),
          prose: String.t(),
          lines: [String.t()],
          subject: String.t() | nil,
          attribute: atom(),
          code: String.t(),
          trailing: boolean()
        }

  @code_span ~r/`+[^`]*`+/
  @quotation ~r/"[^"]*"/

  @doc "Builds a unit from its lines, given as `{number, text}` pairs."
  @spec new(:comment | :doc, [{pos_integer(), String.t()}], keyword()) :: t()
  def new(kind, numbered, fields \\ []) do
    {first, _text} = hd(numbered)
    {last, _text} = List.last(numbered)
    lines = Enum.map(numbered, fn {_number, text} -> text end)
    text = Enum.join(lines, " ")

    unit = %__MODULE__{
      kind: kind,
      line: first,
      last: last,
      text: text,
      prose: prose(text),
      lines: lines
    }

    struct!(unit, fields)
  end

  defp prose(text) do
    text
    |> String.replace(@code_span, "`_`")
    |> String.replace(@quotation, "`_`")
  end
end
