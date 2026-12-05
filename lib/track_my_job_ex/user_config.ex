defmodule TrackMyJobEx.UserConfig do
  @moduledoc """
  Scoped persistence for a user's resume defaults and CV print styles.
  """

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.Repo
  alias TrackMyJobEx.Resumes.Resume
  import Ecto.Query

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

  def update_user_config_and_resumes(%Scope{} = scope, attrs) when is_map(attrs) do
    config = get_user_config(scope)
    changeset = UserConfigSchema.changeset(config, attrs)

    if changeset.valid?,
      do: persist_config_and_resumes(scope, config, changeset),
      else: {:error, changeset}
  end

  def reset_print_css(%Scope{} = scope) do
    update_user_config(scope, %{custom_css: nil})
  end

  defp persist_config_and_resumes(scope, config, changeset) do
    Repo.transaction(fn ->
      config =
        case config.id do
          nil -> Repo.insert!(changeset)
          _id -> Repo.update!(changeset)
        end

      profile_values = Map.take(config, UserConfigSchema.profile_fields())
      now = DateTime.utc_now(:second)

      from(resume in Resume, where: resume.user_id == ^scope.user.id)
      |> Repo.update_all(set: Map.to_list(profile_values) ++ [updated_at: now])

      config
    end)
  end
end
