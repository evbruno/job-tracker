defmodule TrackMyJobExWeb.Markdown do
  @moduledoc """
  Converts user-authored Markdown into sanitized HTML for browser display.
  """

  @doc """
  Renders Markdown with MDEx's sanitizer enabled.

  The returned HTML is safe for insertion into a HEEx template.
  """
  def render(source) when is_binary(source) do
    source
    |> MDEx.to_html!(sanitize: MDEx.Document.default_sanitize_options())
    |> Phoenix.HTML.raw()
  end
end
