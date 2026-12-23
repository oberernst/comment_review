defmodule Mix.Tasks.Comments.Offense do
  @moduledoc "A unit that failed a check, with an excerpt of its text."

  @enforce_keys [:file, :line, :check, :message, :excerpt]
  defstruct [:file, :line, :check, :message, :excerpt]

  @type t :: %__MODULE__{
          file: String.t(),
          line: pos_integer(),
          check: atom(),
          message: String.t(),
          excerpt: String.t()
        }
end
