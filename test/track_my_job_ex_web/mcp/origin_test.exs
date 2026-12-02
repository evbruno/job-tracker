defmodule TrackMyJobExWeb.MCP.OriginTest do
  use ExUnit.Case, async: false

  alias TrackMyJobExWeb.MCP.Origin

  @config_key :mcp_allowed_origins

  setup do
    previous = Application.fetch_env(:track_my_job_ex, @config_key)

    on_exit(fn ->
      case previous do
        {:ok, origins} -> Application.put_env(:track_my_job_ex, @config_key, origins)
        :error -> Application.delete_env(:track_my_job_ex, @config_key)
      end
    end)

    :ok
  end

  test "allows only exact configured Origin values" do
    Application.put_env(:track_my_job_ex, @config_key, [
      "https://client.example",
      "http://localhost:4000"
    ])

    assert Origin.allowed?("https://client.example")
    assert Origin.allowed?("http://localhost:4000")
    refute Origin.allowed?("https://client.example/")
    refute Origin.allowed?("https://evil.example")
    refute Origin.allowed?(nil)
    refute Origin.allowed?(%{})
  end

  test "reads allowed origins from runtime application configuration" do
    Application.put_env(:track_my_job_ex, @config_key, ["https://runtime.example"])

    assert Origin.allowed_origins() == ["https://runtime.example"]
    assert Origin.allowed?("https://runtime.example")
    refute Origin.allowed?("http://localhost:4000")
  end
end
