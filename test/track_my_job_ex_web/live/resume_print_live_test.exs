defmodule TrackMyJobExWeb.ResumePrintLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures
  import TrackMyJobEx.ResumesFixtures

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.UserConfig

  test "prints a standalone resume and applies the user's custom CSS", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)

    resume =
      resume_fixture(scope, %{
        title: "Backend CV",
        email: "ada@example.com",
        full_name: "Ada Lovelace",
        headline: "Backend engineer",
        phone: "555-0100",
        location: "London",
        body: "# Experience\n\nBuilt **systems**.",
        linkedin_url: "https://linkedin.com/in/ada",
        github_url: "https://github.com/ada",
        portfolio_url: "https://ada.dev"
      })

    css = "#print-resume { font-size: 10pt; }"
    assert {:ok, _config} = UserConfig.update_user_config(scope, %{custom_css: css})

    {:ok, view, _html} =
      conn |> log_in_user(user) |> live(~p"/resumes/#{resume.id}/print")

    refute has_element?(view, "#print-resume-title")
    refute has_element?(view, "#print-resume", "Backend CV")
    assert has_element?(view, "#print-resume", "Ada Lovelace")
    assert has_element?(view, "#print-resume-headline.text-xl", "Backend engineer")

    assert has_element?(
             view,
             "#print-resume-contact a[href='mailto:ada@example.com']",
             "ada@example.com"
           )

    assert has_element?(
             view,
             "#print-resume-contact a[href='https://linkedin.com/in/ada']",
             "linkedin.com/in/ada"
           )

    assert has_element?(
             view,
             "#print-resume-contact a[href='https://github.com/ada']",
             "github.com/ada"
           )

    assert has_element?(
             view,
             "#print-resume-contact a[href='https://ada.dev']",
             "ada.dev"
           )

    assert has_element?(view, "#print-resume-contact-details", "555-0100")
    assert has_element?(view, "#print-resume-contact-details", "London")
    assert has_element?(view, "#print-resume-body h1", "Experience")
    assert has_element?(view, "#print-resume-body strong", "systems")
    assert has_element?(view, "#print-resume-button")
    assert has_element?(view, "#custom-print-css")
    refute has_element?(view, "#print-cover-letter")

    view |> element("#print-resume-button") |> render_click()
    assert_push_event(view, "print_resume", %{})

    {:ok, show_view, _html} =
      conn |> log_in_user(user) |> live(~p"/resumes/#{resume.id}")

    assert has_element?(show_view, "#print-resume-cv[href='/resumes/#{resume.id}/print']")
  end

  test "requires authentication", %{conn: conn} do
    assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/resumes/1/print")
  end

  test "another user's resume behaves as not found", %{conn: conn} do
    user = user_fixture()
    other_user = user_fixture()
    resume = resume_fixture(Scope.for_user(other_user))

    assert {:error, {:live_redirect, %{to: "/resumes", flash: flash}}} =
             conn |> log_in_user(user) |> live(~p"/resumes/#{resume.id}/print")

    assert flash["error"] == "Resume not found."
  end
end
