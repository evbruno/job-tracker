defmodule TrackMyJobExWeb.ResumeLive.Print do
  @moduledoc """
  Presents one user-owned resume for browser printing.
  """

  use TrackMyJobExWeb, :live_view

  alias TrackMyJobEx.Accounts.UserConfig, as: UserConfigSchema
  alias TrackMyJobEx.Resumes
  alias TrackMyJobEx.UserConfig

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    scope = socket.assigns.current_scope

    case Resumes.get_resume(scope, id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Resume not found.")
         |> push_navigate(to: ~p"/resumes")}

      resume ->
        css =
          scope
          |> UserConfig.get_user_config()
          |> UserConfigSchema.safe_print_css()

        {:ok,
         socket
         |> assign(:page_title, resume.title)
         |> assign(:resume, resume)
         |> assign(:custom_css, css)}
    end
  end

  @impl true
  def handle_event("print", _params, socket) do
    {:noreply, push_event(socket, "print_resume", %{})}
  end
end
