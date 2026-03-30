defmodule Tunez.Music.Calculations.SecondsToMinutes do
  use Ash.Resource.Calculation

  # The calculate callback is not the optimal approach to writing calculations
  # in separate calculation modules.
  @impl true
  def calculate(tracks, _opts, _context) do
    Enum.map(tracks, fn %{duration_seconds: duration} ->
      seconds =
        rem(duration, 60)
        |> Integer.to_string()
        |> String.pad_leading(2, "0")

      "#{div(duration, 60)}:#{seconds}"
    end)
  end

  # The expression callback is an actual expression. This callback will be preferred
  # over calculate callbacks when making calculations (lol, yeah).

  # This is because (as it turns out) "the database is generally a much more
  # optimized place for running logic with its query planning and indexing:
  # nearly anything that we can push into the  database, we should."
  @impl true
  def expression(_opts, _context) do
    expr(
      fragment("? / 60 || to_char(? * interval '1s', ':SS')",
                duration_seconds, duration_seconds)
    )
  end
end
