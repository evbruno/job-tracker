defmodule TrackMyJobExWeb.ApplicationLive.Print do
  @moduledoc """
  Presents only an application's linked resume and optional cover letter for
  browser printing.
  """

  use TrackMyJobExWeb, :live_view

  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.JobApplications
  alias TrackMyJobEx.UserConfig

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    scope = socket.assigns.current_scope

    case JobApplications.get_application(scope, id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Application not found.")
         |> push_navigate(to: ~p"/applications")}

      %{resume: nil} ->
        {:ok,
         socket
         |> put_flash(:error, "This application has no linked resume.")
         |> push_navigate(to: ~p"/applications/#{id}")}

      application ->
        css =
          scope
          |> UserConfig.get_user_config()
          |> UserConfigSchema.safe_print_css()

        {:ok,
         socket
         |> assign(:page_title, application.resume.title)
         |> assign(:application, application)
         |> assign(:custom_css, css)}
    end
  end

  @impl true
  def handle_event("print", _params, socket) do
    {:noreply, push_event(socket, "print_documents", %{})}
  end
end
