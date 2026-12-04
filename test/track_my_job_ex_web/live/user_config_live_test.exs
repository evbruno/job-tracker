defmodule TrackMyJobExWeb.UserConfigLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures
  import TrackMyJobEx.ResumesFixtures

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.UserConfig

  test "saves profile defaults and pre-fills a new resume", %{conn: conn} do
    user = user_fixture()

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

  test "saves and updates profile fields on all owned resumes only", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)
    resume = resume_fixture(scope, %{title: "Keep title", body: "Keep body"})
    other_user = user_fixture()
    other_resume = resume_fixture(Scope.for_user(other_user), %{full_name: "Other"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    render_submit(view, "save", %{
      "user_config" => %{"full_name" => "Ada Lovelace", "headline" => "Engineer"},
      "save_mode" => "update_resumes"
    })

    assert has_element?(view, "#flash-info", "User Config saved and all resumes updated.")

    updated = TrackMyJobEx.Resumes.get_resume(scope, resume.id)
    assert updated.full_name == "Ada Lovelace"
    assert updated.headline == "Engineer"
    assert updated.title == "Keep title"
    assert updated.body == "Keep body"

    assert TrackMyJobEx.Resumes.get_resume(Scope.for_user(other_user), other_resume.id).full_name ==
             "Other"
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
