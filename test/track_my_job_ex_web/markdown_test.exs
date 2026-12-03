defmodule TrackMyJobExWeb.MarkdownTest do
  use ExUnit.Case, async: true

  alias TrackMyJobExWeb.Markdown

  test "renders Markdown formatting and keeps plain text readable" do
    html =
      Markdown.render("""
      # Experience

      Built **reliable** systems.
      """)
      |> Phoenix.HTML.safe_to_string()

    assert html =~ "<h1>Experience</h1>"
    assert html =~ "<strong>reliable</strong>"
    assert html =~ "Built"
    assert html =~ "systems."
  end

  test "sanitizes raw HTML and unsafe links" do
    html =
      Markdown.render("""
      <script>alert("xss")</script>
      <img src=x onerror=alert("xss")>

      [unsafe](javascript:alert("xss"))
      """)
      |> Phoenix.HTML.safe_to_string()

    refute html =~ "<script"
    refute html =~ "<img"
    refute html =~ "<img"
    refute html =~ "javascript:"
    assert html =~ "&lt;img"
  end
end
