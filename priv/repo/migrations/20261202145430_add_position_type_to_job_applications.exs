defmodule TrackMyJobEx.Repo.Migrations.AddPositionTypeToJobApplications do
  use Ecto.Migration

  def change do
    alter table(:job_applications) do
      add :position_type, :string
    end

    create index(:job_applications, [:user_id, :position_type])
  end
end
