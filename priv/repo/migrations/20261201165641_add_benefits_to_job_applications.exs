defmodule TrackMyJobEx.Repo.Migrations.AddBenefitsToJobApplications do
  use Ecto.Migration

  def change do
    alter table(:job_applications) do
      add :benefits, :text
    end
  end
end
