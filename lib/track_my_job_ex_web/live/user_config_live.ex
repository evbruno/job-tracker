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
     |> assign(:pending_update_all, nil)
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

  def handle_event("save", %{"user_config" => params, "save_mode" => "update_all"}, socket) do
    changeset = UserConfigSchema.changeset(socket.assigns.config, params)

    if changeset.valid? do
      {:noreply, assign(socket, :pending_update_all, params)}
    else
      {:noreply, assign(socket, :form, to_form(%{changeset | action: :validate}))}
    end
  end

  def handle_event("save", %{"user_config" => params}, socket) do
    save_config(socket, params, false)
  end

  def handle_event("cancel_update_all", _params, socket) do
    {:noreply, assign(socket, :pending_update_all, nil)}
  end

  def handle_event(
        "confirm_update_all",
        _params,
        %{assigns: %{pending_update_all: params}} = socket
      )
      when is_map(params) do
    socket
    |> assign(:pending_update_all, nil)
    |> save_config(params, true)
  end

  def handle_event("confirm_update_all", _params, socket), do: {:noreply, socket}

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

  defp save_config(socket, params, update_all?) do
    result =
      if update_all? do
        UserConfig.update_user_config_and_resumes(socket.assigns.current_scope, params)
      else
        UserConfig.update_user_config(socket.assigns.current_scope, params)
      end

    case result do
      {:ok, config} ->
        message =
          if update_all? do
            "User Config saved. All resumes updated."
          else
            "User Config saved."
          end

        {:noreply,
         socket
         |> assign(:config, config)
         |> assign(:form, to_form(UserConfigSchema.changeset(config, %{})))
         |> put_flash(:info, message)}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end
end
