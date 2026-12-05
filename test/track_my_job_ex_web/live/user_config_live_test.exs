defmodule TrackMyJobExWeb.UserConfigLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures
  import TrackMyJobEx.ResumesFixtures

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.UserConfig

  test "saves profile defaults and pre-fills a new resume", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)
    existing_resume = resume_fixture(scope, %{full_name: "Existing Name"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> form("#user-config-form", %{
      "user_config" => %{
        "full_name" => "Ada Lovelace",
        "headline" => "Engineer",
        "phone" => "555-0100",
        "location" => "London",
        "linkedin_url" => "https://linkedin.example/ada"
      }
    })
    |> render_submit()

    assert has_element?(view, "#flash-info", "User Config saved.")

    assert TrackMyJobEx.Resumes.get_resume!(scope, existing_resume.id).full_name ==
             "Existing Name"

    {:ok, resume_view, _html} =
      conn |> log_in_user(user) |> live(~p"/resumes/new")

    assert has_element?(resume_view, "#resume_full_name[value='Ada Lovelace']")
    assert has_element?(resume_view, "#resume_headline[value='Engineer']")
    assert has_element?(resume_view, "#resume_phone[value='555-0100']")
    assert has_element?(resume_view, "#resume_location[value='London']")
    assert has_element?(resume_view, "#resume_linkedin_url[value='https://linkedin.example/ada']")
  end

  test "resets only the custom CSS and keeps defaults", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)

    assert {:ok, _config} =
             UserConfig.update_user_config(scope, %{
               full_name: "Ada",
               custom_css: ".print-document { font-size: 10pt; }"
             })

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")
    view |> element("#reset-custom-css") |> render_click()

    config = UserConfig.get_user_config(scope)
    assert config.custom_css == nil
    assert config.full_name == "Ada"
    assert has_element?(view, "#user_config_full_name[value='Ada']")
  end

  test "save and update all resumes replaces profile values only for the owner", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)
    resume = resume_fixture(scope, %{full_name: "Old Name", headline: "Old headline"})
    other_user = user_fixture()
    other_resume = resume_fixture(Scope.for_user(other_user), %{full_name: "Keep Name"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> render_submit("save", %{
      "save_action" => "all_resumes",
      "user_config" => %{"full_name" => "New Name", "headline" => "New headline"}
    })

    assert has_element?(view, "#flash-info", "all resumes updated")
    assert TrackMyJobEx.Resumes.get_resume!(scope, resume.id).full_name == "New Name"
    assert TrackMyJobEx.Resumes.get_resume!(scope, resume.id).headline == "New headline"

    assert TrackMyJobEx.Resumes.get_resume!(Scope.for_user(other_user), other_resume.id).full_name ==
             "Keep Name"
  end

  test "rejects invalid external-resource CSS", %{conn: conn} do
    user = user_fixture()
    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    html =
      view
      |> form("#user-config-form", %{
        "user_config" => %{"custom_css" => "@import url(https://bad.example/style.css);"}
      })
      |> render_submit()

    assert html =~ "cannot load external resources"
    assert UserConfig.get_user_config(Scope.for_user(user)).custom_css == nil
  end

  test "User Config is linked in navigation and protected", %{conn: conn} do
    user = user_fixture()
    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    assert has_element?(view, "#nav-user-config[href='/user-config']")
    assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/user-config")
  end
end
