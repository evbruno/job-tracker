defmodule TrackMyJobEx.Repo.Migrations.AddFitToJobApplications do
  use Ecto.Migration

  def change do
    alter table(:job_applications) do
      add :fit, :string
    end
  end
end
