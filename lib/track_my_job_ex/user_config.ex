defmodule TrackMyJobEx.UserConfig do
  @moduledoc """
  Scoped persistence for a user's resume defaults and CV print styles.
  """

  import Ecto.Query

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.Repo

  def get_user_config(%Scope{} = scope) do
    Repo.get_by(UserConfigSchema, user_id: scope.user.id) ||
      %UserConfigSchema{user_id: scope.user.id}
  end

  def update_user_config(%Scope{} = scope, attrs) when is_map(attrs) do
    case Repo.get_by(UserConfigSchema, user_id: scope.user.id) do
      nil ->
        %UserConfigSchema{user_id: scope.user.id}
        |> UserConfigSchema.changeset(attrs)
        |> Repo.insert()

      config ->
        config
        |> UserConfigSchema.changeset(attrs)
        |> Repo.update()
    end
  end

  def save_and_update_resumes(%Scope{} = scope, attrs) when is_map(attrs) do
    Repo.transaction(fn ->
      config =
        case update_user_config(scope, attrs) do
          {:ok, config} -> config
          {:error, changeset} -> Repo.rollback(changeset)
        end

      profile =
        config
        |> Map.take(UserConfigSchema.profile_fields())
        |> Map.put(:email, config.email || scope.user.email)

      Repo.update_all(
        from(resume in TrackMyJobEx.Resumes.Resume,
          where: resume.user_id == ^scope.user.id
        ),
        set: Map.to_list(profile) ++ [updated_at: DateTime.utc_now(:second)]
      )

      config
    end)
  end

  def reset_print_css(%Scope{} = scope) do
    update_user_config(scope, %{custom_css: nil})
  end
end
