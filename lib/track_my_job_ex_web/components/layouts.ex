defmodule TrackMyJobExWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use TrackMyJobExWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  attr :active, :atom,
    default: nil,
    doc: "the navigation section to highlight: :dashboard, :applications, :resumes, :tags, or nil"

  attr :print, :boolean, default: false

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class={["flex min-h-screen flex-col bg-canvas", @print && "print-layout"]}>
      <header class="sticky top-0 z-40 border-b border-rule bg-surface/95 shadow-sm backdrop-blur">
        <div class="mx-auto flex w-full max-w-7xl flex-wrap items-center gap-x-7 gap-y-2 px-4 py-3 sm:px-6 lg:px-8">
          <.link
            navigate={~p"/"}
            class="flex shrink-0 items-center rounded-sm focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-brand"
          >
            <img src="/images/job-tracker-logo.png" alt="Job Tracker beta" class="h-9 w-auto" />
          </.link>

          <nav
            :if={@current_scope && @current_scope.user}
            id="main-nav"
            aria-label="Main navigation"
            class="order-last w-full sm:order-none sm:w-auto"
          >
            <ul class="flex items-center gap-4 whitespace-nowrap text-sm sm:gap-5">
              <li>
                <.link
                  navigate={~p"/"}
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :dashboard)]}
                  aria-label="Dashboard"
                  aria-current={@active == :dashboard && "page"}
                >
                  <.icon name="hero-squares-2x2" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">Dashboard</span>
                </.link>
              </li>
              <li>
                <.link
                  navigate={~p"/applications"}
                  id="nav-applications"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :applications)]}
                  aria-label="Applications"
                  aria-current={@active == :applications && "page"}
                >
                  <.icon name="hero-briefcase" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">Applications</span>
                </.link>
              </li>
              <li>
                <.link
                  navigate={~p"/resumes"}
                  id="nav-resumes"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :resumes)]}
                  aria-label="Resumes"
                  aria-current={@active == :resumes && "page"}
                >
                  <.icon name="hero-document-text" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">Resumes</span>
                </.link>
              </li>
              <li>
                <.link
                  navigate={~p"/tags"}
                  id="nav-tags"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :tags)]}
                  aria-label="Tags"
                  aria-current={@active == :tags && "page"}
                >
                  <.icon name="hero-tag" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">Tags</span>
                </.link>
              </li>
              <li>
                <.link
                  navigate={~p"/mcp-tokens"}
                  id="nav-mcp-tokens"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :mcp_tokens)]}
                  aria-label="MCP"
                  aria-current={@active == :mcp_tokens && "page"}
                >
                  <.icon name="hero-key" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">MCP</span>
                </.link>
              </li>
              <li>
                <.link
                  navigate={~p"/user-config"}
                  id="nav-user-config"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :user_config)]}
                  aria-label="User Config"
                  aria-current={@active == :user_config && "page"}
                >
                  <.icon name="hero-cog-6-tooth" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">User Config</span>
                </.link>
              </li>
              <li :if={@current_scope.user.is_admin}>
                <.link
                  navigate={~p"/admin"}
                  id="nav-admin"
                  class={["inline-flex items-center gap-1.5", nav_link(@active == :admin)]}
                  aria-label="Admin"
                  aria-current={@active == :admin && "page"}
                >
                  <.icon name="hero-shield-check" class="size-5 sm:size-4" />
                  <span class="hidden sm:inline">Admin</span>
                </.link>
              </li>
            </ul>
          </nav>

          <div class="ml-auto flex items-center gap-3">
            <span
              :if={@current_scope && @current_scope.user}
              id="current-user-email"
              class="hidden max-w-56 truncate font-mono text-xs text-ink-muted md:block"
            >
              {@current_scope.user.email}
            </span>
            <.link
              :if={@current_scope && @current_scope.user}
              href={~p"/users/log-out"}
              method="delete"
              id="log-out"
              class="inline-flex min-h-10 items-center rounded-full px-3 text-sm font-medium text-ink-muted transition-colors hover:bg-canvas hover:text-ink"
            >
              Log out
            </.link>
          </div>
        </div>
      </header>

      <main class="mx-auto w-full max-w-7xl flex-1 px-4 py-7 sm:px-6 sm:py-10 lg:px-8">
        {render_slot(@inner_block)}
      </main>

      <footer class="border-t border-rule bg-surface">
        <div class="mx-auto w-full max-w-7xl px-4 py-4 text-xs text-ink-muted sm:px-6 lg:px-8">
          Job Tracker beta <span aria-hidden="true">·</span>
          Applications, resumes, tags, and status history.
        </div>
      </footer>

      <div
        :if={@current_scope && @current_scope.user}
        id="timezone-detector"
        class="sr-only"
        phx-hook=".DetectTimezone"
      >
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".DetectTimezone">
        export default {
          mounted() {
            const timeZone = Intl.DateTimeFormat().resolvedOptions().timeZone
            if (timeZone) this.pushEvent("detect_timezone", {time_zone: timeZone})
          }
        }
      </script>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  defp nav_link(true) do
    "border-b-2 border-brand pb-0.5 font-medium text-ink"
  end

  defp nav_link(false) do
    "border-b-2 border-transparent pb-0.5 text-ink-muted hover:border-rule hover:text-ink"
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end
