defmodule TrackMyJobEx.Repo.Migrations.AddNotPursuingStatus do
  use Ecto.Migration

  def change do
    execute(
      "INSERT INTO statuses (slug, name, position) VALUES ('not_pursuing', 'Not Pursuing', 15)",
      "DELETE FROM statuses WHERE slug = 'not_pursuing'"
    )
  end
end
