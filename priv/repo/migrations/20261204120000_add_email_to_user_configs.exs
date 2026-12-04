defmodule TrackMyJobEx.Repo.Migrations.AddEmailToUserConfigs do
  use Ecto.Migration

  def change do
    alter table(:user_configs) do
      add :email, :string
    end
  end
end
