defmodule TrackMyJobEx.Repo.Migrations.AddTagNameUniqueIndex do
  use Ecto.Migration

  # The functional index is portable between SQLite and PostgreSQL.
  def up do
    create unique_index(:tags, [:user_id, "lower(name)"], name: :tags_user_id_name_index)
  end

  def down do
    execute("DROP INDEX IF EXISTS tags_user_id_name_index")
  end
end
