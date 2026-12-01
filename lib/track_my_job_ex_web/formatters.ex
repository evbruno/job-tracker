defmodule TrackMyJobExWeb.Formatters do
  @moduledoc """
  Helpers for displaying domain values in templates.

  Timestamps are stored in UTC and formatted in the user's preferred time zone.
  """

  @doc """
  Formats a UTC datetime for display in the requested time zone.

      iex> TrackMyJobExWeb.Formatters.format_datetime(~U[2026-11-14 09:30:00Z], "America/Los_Angeles")
      "2026-11-14 01:30 PST"
  """
  def format_datetime(nil, _time_zone), do: ""

  def format_datetime(%DateTime{} = datetime, time_zone) when is_binary(time_zone) do
    local_datetime =
      case DateTime.shift_zone(datetime, time_zone) do
        {:ok, shifted} -> shifted
        {:error, _reason} -> DateTime.shift_zone!(datetime, "Etc/UTC")
      end

    Calendar.strftime(local_datetime, "%Y-%m-%d %H:%M") <> " " <> local_datetime.zone_abbr
  end

  def format_datetime(%DateTime{} = datetime, _time_zone),
    do: format_datetime(datetime, "Etc/UTC")

  @doc "Formats a datetime in UTC for screens not yet using the user preference."
  def format_utc_datetime(datetime), do: format_datetime(datetime, "Etc/UTC")

  @doc """
  Returns the URL when it is a safe absolute `http`/`https` URL, otherwise `nil`.
  """
  def safe_http_url(url) when is_binary(url) do
    case URI.new(url) do
      {:ok, %URI{scheme: scheme, host: host}}
      when scheme in ["http", "https"] and is_binary(host) and host != "" ->
        url

      _ ->
        nil
    end
  end

  def safe_http_url(_url), do: nil
end
