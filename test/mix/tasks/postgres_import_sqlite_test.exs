defmodule Mix.Tasks.Postgres.ImportSqliteTest do
  use TrackMyJobEx.DataCase, async: false

  import ExUnit.CaptureIO

  alias Mix.Tasks.Postgres.ImportSqlite
  alias TrackMyJobEx.Accounts.User

  alias TrackMyJobEx.JobApplications.{
    ApplicationStatusHistory,
    ApplicationTag,
    JobApplication,
    Status
  }

  alias TrackMyJobEx.Repo
  alias TrackMyJobEx.SQLiteSourceRepo
  alias TrackMyJobEx.Tags.Tag

  test "imports all relational data, preserves ids, and advances PostgreSQL sequences" do
    source_path =
      Path.join(
        System.tmp_dir!(),
        "job_tracker_import_#{System.unique_integer([:positive])}.db"
      )

    on_exit(fn ->
      File.rm(source_path)
      File.rm(source_path <> "-wal")
      File.rm(source_path <> "-shm")
    end)

    start_supervised!({SQLiteSourceRepo, database: source_path, pool_size: 1})

    migrations =
      Application.app_dir(:track_my_job_ex, "priv/repo/migrations")
      |> Path.join("*.exs")
      |> Path.wildcard()
      |> Enum.map(fn file ->
        [version, name] = file |> Path.basename(".exs") |> String.split("_", parts: 2)
        module = Module.concat(TrackMyJobEx.Repo.Migrations, Macro.camelize(name))

        # The test alias may have loaded these migrations for PostgreSQL already.
        # Passing modules avoids recompiling them for the SQLite source database.
        unless Code.ensure_loaded?(module), do: Code.require_file(file)

        {String.to_integer(version), module}
      end)

    Ecto.Migrator.run(SQLiteSourceRepo, migrations, :up, all: true)

    now = DateTime.utc_now() |> DateTime.truncate(:second)
    user = SQLiteSourceRepo.insert!(%User{email: "sqlite@example.com", hashed_password: "hash"})
    status = SQLiteSourceRepo.get_by!(Status, slug: "interested")

    application =
      SQLiteSourceRepo.insert!(%JobApplication{
        position: "Imported Engineer",
        company_name: "SQLite Company",
        user_id: user.id,
        status_id: status.id,
        inserted_at: now,
        updated_at: now
      })

    tag =
      SQLiteSourceRepo.insert!(%Tag{
        name: "Imported",
        user_id: user.id,
        inserted_at: now,
        updated_at: now
      })

    SQLiteSourceRepo.insert!(%ApplicationStatusHistory{
      application_id: application.id,
      new_status_id: status.id,
      changed_at: now
    })

    SQLiteSourceRepo.insert!(%ApplicationTag{
      application_id: application.id,
      tag_id: tag.id
    })

    capture_io(fn -> ImportSqlite.run([source_path]) end)

    assert %User{id: user_id, email: "sqlite@example.com"} = Repo.get(User, user.id)
    assert user_id == user.id
    assert Repo.get!(JobApplication, application.id).company_name == "SQLite Company"
    assert Repo.get_by!(ApplicationStatusHistory, application_id: application.id)
    assert Repo.get_by!(ApplicationTag, application_id: application.id, tag_id: tag.id)
    assert Repo.get!(Tag, tag.id).name == "Imported"

    next_user =
      Repo.insert!(%User{
        email: "next@example.com",
        hashed_password: "hash",
        inserted_at: now,
        updated_at: now
      })

    assert next_user.id > user.id

    assert_raise Mix.Error, ~r/table users is not empty/, fn ->
      capture_io(fn -> ImportSqlite.run([source_path]) end)
    end
  end
end
