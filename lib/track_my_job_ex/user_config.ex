defmodule TrackMyJobEx.UserConfig do
  @moduledoc """
  Scoped persistence for a user's resume defaults and CV print styles.
  """

  import Ecto.Query, warn: false

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.Repo
  alias TrackMyJobEx.Resumes.Resume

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

  @doc """
  Saves profile defaults and copies them to all of the user's existing resumes.

  Resume-specific fields such as title, email, body, and tags are preserved.
  """
  def update_user_config_and_resumes(%Scope{} = scope, attrs) when is_map(attrs) do
    Repo.transaction(fn ->
      config =
        case Repo.get_by(UserConfigSchema, user_id: scope.user.id) do
          nil -> %UserConfigSchema{user_id: scope.user.id}
          config -> config
        end

      changeset = UserConfigSchema.changeset(config, attrs)

      config =
        case Repo.insert_or_update(changeset) do
          {:ok, config} -> config
          {:error, changeset} -> Repo.rollback(changeset)
        end

      profile_values = Map.take(config, UserConfigSchema.profile_fields())
      now = DateTime.utc_now(:second)

      from(resume in Resume, where: resume.user_id == ^scope.user.id)
      |> Repo.update_all(set: Map.to_list(profile_values) ++ [updated_at: now])

      config
    end)
    |> case do
      {:ok, config} -> {:ok, config}
      {:error, changeset} -> {:error, changeset}
    end
  end

  def reset_print_css(%Scope{} = scope) do
    update_user_config(scope, %{custom_css: nil})
  end
end
