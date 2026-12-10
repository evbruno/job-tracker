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
  Saves the user's config and applies its shared profile fields to every resume
  owned by the same user in one transaction.
  """
  def update_user_config_and_resumes(%Scope{} = scope, attrs) when is_map(attrs) do
    Repo.transaction(fn ->
      case update_user_config(scope, attrs) do
        {:ok, config} ->
          update_all_resumes(scope, config)
          config

        {:error, changeset} ->
          Repo.rollback(changeset)
      end
    end)
  end

  def reset_print_css(%Scope{} = scope) do
    update_user_config(scope, %{custom_css: nil})
  end

  defp update_all_resumes(%Scope{} = scope, %UserConfigSchema{} = config) do
    now = DateTime.utc_now(:second)

    values =
      config
      |> Map.take(UserConfigSchema.shared_fields())
      |> Map.put(:email, config.email || scope.user.email)
      |> Map.put(:updated_at, now)

    from(resume in Resume, where: resume.user_id == ^scope.user.id)
    |> Repo.update_all(set: Map.to_list(values))

    :ok
  end
end
