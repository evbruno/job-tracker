defmodule TrackMyJobExWeb.UserConfigLive do
  @moduledoc """
  Edits the signed-in user's resume defaults and CV print CSS.
  """

  use TrackMyJobExWeb, :live_view

  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.UserConfig

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    config = UserConfig.get_user_config(scope)

    {:ok,
     socket
     |> assign(:page_title, "User Config")
     |> assign(:config, config)
     |> assign(:form, to_form(UserConfigSchema.changeset(config, %{})))}
  end

  @impl true
  def handle_event("validate", %{"user_config" => params}, socket) do
    form =
      socket.assigns.config
      |> UserConfigSchema.changeset(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :form, form)}
  end

  def handle_event("save", %{"user_config" => params}, socket) do
    scope = socket.assigns.current_scope

    case UserConfig.update_user_config(scope, params) do
      {:ok, config} ->
        {:noreply,
         socket
         |> assign(:config, config)
         |> assign(:form, to_form(UserConfigSchema.changeset(config, %{})))
         |> put_flash(:info, "User Config saved.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  def handle_event("reset_css", _params, socket) do
    case UserConfig.reset_print_css(socket.assigns.current_scope) do
      {:ok, config} ->
        {:noreply,
         socket
         |> assign(:config, config)
         |> assign(:form, to_form(UserConfigSchema.changeset(config, %{})))
         |> put_flash(:info, "Custom CV CSS reset.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end
end
