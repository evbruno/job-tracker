defmodule TrackMyJobExWeb.ApplicationPrintLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures
  import TrackMyJobEx.JobApplicationsFixtures
  import TrackMyJobEx.ResumesFixtures

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.JobApplications
  alias TrackMyJobEx.UserConfig

  test "prints only the linked documents and applies safe custom CSS", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)

    resume =
      resume_fixture(scope, %{title: "Backend CV", body: "# Experience\n\nBuilt **systems**."})

    {:ok, application} =
      JobApplications.create_application(scope, %{
        position: "Private role heading",
        company_name: "Private company",
        resume_id: resume.id,
        cover_letter: "## Why me\n\nI build **systems**."
      })

    css = ".print-document { font-size: 10pt; }"
    assert {:ok, _config} = UserConfig.update_user_config(scope, %{custom_css: css})

    {:ok, view, _html} =
      conn |> log_in_user(user) |> live(~p"/applications/#{application.id}/print")

    assert has_element?(view, "#print-documents")
    assert has_element?(view, "#print-resume-title", "Backend CV")
    assert has_element?(view, "#print-resume-body h1", "Experience")
    assert has_element?(view, "#print-resume-body strong", "systems")
    assert has_element?(view, "#print-cover-letter h2", "Why me")
    assert has_element?(view, "#custom-print-css")
    refute has_element?(view, "#print-application-heading")
    refute has_element?(view, "#print-resume", "Private role heading")
    refute has_element?(view, "#print-resume", "Private company")

    _html = view |> element("#print-documents") |> render_click()

    assert_push_event(view, "print_documents", %{})

    style_text =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#custom-print-css")
      |> LazyHTML.text()

    assert style_text =~ css
  end

  test "redirects when the application has no linked resume", %{conn: conn} do
    user = user_fixture()
    application = application_fixture(Scope.for_user(user))

    assert {:error, {:live_redirect, %{to: path, flash: flash}}} =
             conn |> log_in_user(user) |> live(~p"/applications/#{application.id}/print")

    assert path == ~p"/applications/#{application.id}"
    assert flash["error"] == "This application has no linked resume."
  end

  test "another user's application behaves as not found", %{conn: conn} do
    user = user_fixture()
    other_user = user_fixture()
    application = application_fixture(Scope.for_user(other_user))

    assert {:error, {:live_redirect, %{to: "/applications", flash: flash}}} =
             conn |> log_in_user(user) |> live(~p"/applications/#{application.id}/print")

    assert flash["error"] == "Application not found."
  end
end
