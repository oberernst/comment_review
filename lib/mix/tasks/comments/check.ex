defmodule Mix.Tasks.Comments.Check do
  @moduledoc "A convention `mix comments` reports on. An offense names it by `id`."

  @enforce_keys [:id, :title]
  defstruct [:id, :title]

  @type t :: %__MODULE__{id: atom(), title: String.t()}
end
