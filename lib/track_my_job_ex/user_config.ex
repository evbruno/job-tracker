defmodule TrackMyJobEx.UserConfig do
  @moduledoc """
  Scoped persistence for a user's resume defaults and CV print styles.
  """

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

  def reset_print_css(%Scope{} = scope) do
    update_user_config(scope, %{custom_css: nil})
  end
end
