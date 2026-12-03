defmodule TrackMyJobEx.Repo.Migrations.CreateUserConfigs do
  use Ecto.Migration

  def change do
    create table(:user_configs) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :full_name, :string
      add :headline, :string
      add :phone, :string
      add :location, :string
      add :linkedin_url, :string
      add :github_url, :string
      add :portfolio_url, :string
      add :custom_css, :text

      timestamps(type: :utc_datetime)
    end

    create unique_index(:user_configs, [:user_id])
  end
end
