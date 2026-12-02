defmodule Mix.Tasks.Postgres.ImportSqlite do
  @shortdoc "Import an existing SQLite database into PostgreSQL"

  @moduledoc """
  Imports all application data from a SQLite database into the configured
  PostgreSQL database.

      mix postgres.import_sqlite PATH_TO_SQLITE_DATABASE

  The PostgreSQL database must already have the current schema migrated and
  must contain no application data. The import runs in one transaction and
  preserves primary keys, timestamps, authentication tokens, and OAuth data.
  The SQLite file is read-only and is never modified.
  """

  use Mix.Task

  alias TrackMyJobEx.Repo
  alias TrackMyJobEx.SQLiteSourceRepo

  alias TrackMyJobEx.Accounts.{
    MCPOAuthClient,
    MCPOAuthCode,
    MCPOAuthToken,
    MCPToken,
    User,
    UserToken
  }

  alias TrackMyJobEx.JobApplications.{
    ApplicationStatusHistory,
    ApplicationTag,
    JobApplication,
    Status
  }

  alias TrackMyJobEx.Resumes.{Resume, ResumeTag}
  alias TrackMyJobEx.Tags.Tag

  @tables [
    {User, "users"},
    {UserToken, "users_tokens"},
    {Status, "statuses"},
    {JobApplication, "job_applications"},
    {Tag, "tags"},
    {ApplicationStatusHistory, "application_status_histories"},
    {ApplicationTag, "application_tags"},
    {Resume, "resumes"},
    {ResumeTag, "resume_tags"},
    {MCPToken, "mcp_tokens"},
    {MCPOAuthClient, "mcp_oauth_clients"},
    {MCPOAuthCode, "mcp_oauth_codes"},
    {MCPOAuthToken, "mcp_oauth_tokens"}
  ]

  @impl Mix.Task
  def run([source_path]) do
    Mix.Task.run("app.start")

    source_path = Path.expand(source_path)
    unless File.regular?(source_path), do: Mix.raise("SQLite database not found: #{source_path}")

    stop_source_repo? = start_source_repo!(source_path)

    try do
      import_data!()
    after
      if stop_source_repo?, do: SQLiteSourceRepo.stop()
    end
  end

  def run(_args) do
    Mix.raise("Usage: mix postgres.import_sqlite PATH_TO_SQLITE_DATABASE")
  end

  defp start_source_repo!(path) do
    case SQLiteSourceRepo.start_link(database: path, pool_size: 1, foreign_keys: :on) do
      {:ok, _pid} -> true
      {:error, {:already_started, _pid}} -> false
      {:error, reason} -> Mix.raise("Could not open SQLite source database: #{inspect(reason)}")
    end
  end

  defp import_data! do
    verify_empty_target!()

    result =
      Repo.transaction(fn ->
        Repo.delete_all(Status)

        Enum.each(@tables, fn {schema, table} ->
          rows = SQLiteSourceRepo.all(schema)
          insert_rows!(schema, rows)
          Mix.shell().info("Imported #{length(rows)} rows from #{table}")
        end)

        reset_sequences!()
      end)

    case result do
      {:ok, _} -> Mix.shell().info("SQLite data import completed")
      {:error, reason} -> Mix.raise("SQLite data import rolled back: #{inspect(reason)}")
    end
  end

  defp verify_empty_target! do
    Enum.each(@tables, fn {_schema, table} ->
      if table != "statuses" and Repo.query!("SELECT 1 FROM #{table} LIMIT 1").rows != [] do
        Mix.raise(
          "PostgreSQL table #{table} is not empty; import requires a fresh migrated database"
        )
      end
    end)
  end

  defp insert_rows!(_schema, []), do: :ok

  defp insert_rows!(schema, rows) do
    fields = schema.__schema__(:fields)
    entries = Enum.map(rows, &Map.take(Map.from_struct(&1), fields))
    {count, _} = Repo.insert_all(schema, entries)
    if count != length(rows), do: Repo.rollback({:unexpected_insert_count, schema, count})
  end

  defp reset_sequences! do
    Enum.each(@tables, fn {schema, table} ->
      if :id in schema.__schema__(:fields) do
        Repo.query!(
          "SELECT setval(pg_get_serial_sequence('#{table}', 'id'), " <>
            "COALESCE((SELECT MAX(id) FROM #{table}), 1), EXISTS(SELECT 1 FROM #{table}))"
        )
      end
    end)
  end
end
