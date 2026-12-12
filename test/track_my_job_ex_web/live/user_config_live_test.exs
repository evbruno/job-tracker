defmodule TrackMyJobExWeb.UserConfigLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.Resumes
  alias TrackMyJobEx.ResumesFixtures
  alias TrackMyJobEx.UserConfig

  test "shows the signed-in email and current timezone as read-only account details", %{
    conn: conn
  } do
    user = user_fixture()

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    assert has_element?(view, "#user-config-account-email", user.email)
    assert has_element?(view, "#user-config-time-zone", "UTC (default)")

    {:ok, user} =
      TrackMyJobEx.Accounts.update_user_time_zone(
        Scope.for_user(user),
        "America/Los_Angeles"
      )

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")
    assert has_element?(view, "#user-config-time-zone", "America/Los_Angeles")
    refute has_element?(view, "#user-config-time-zone input")
  end

  test "saves profile defaults and pre-fills a new resume", %{conn: conn} do
    user = user_fixture()

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> form("#user-config-form", %{
      "user_config" => %{
        "email" => "default@example.com",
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

    assert has_element?(resume_view, "#resume_email[value='default@example.com']")
    assert has_element?(resume_view, "#resume_full_name[value='Ada Lovelace']")
    assert has_element?(resume_view, "#resume_headline[value='Engineer']")
    assert has_element?(resume_view, "#resume_phone[value='555-0100']")
    assert has_element?(resume_view, "#resume_location[value='London']")
    assert has_element?(resume_view, "#resume_linkedin_url[value='https://linkedin.example/ada']")
  end

  test "Save updates only the defaults and leaves existing resumes untouched", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)

    resume =
      ResumesFixtures.resume_fixture(scope, %{full_name: "Existing Name", phone: "111"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> form("#user-config-form", %{
      "user_config" => %{
        "email" => "default@example.com",
        "full_name" => "New Default",
        "phone" => "999"
      }
    })
    |> put_submitter("button[name=save_mode][value=save]")
    |> render_submit()

    assert has_element?(view, "#flash-info", "User Config saved.")

    config = UserConfig.get_user_config(scope)
    assert config.full_name == "New Default"
    assert config.email == "default@example.com"

    updated = Resumes.get_resume(scope, resume.id)
    assert updated.full_name == "Existing Name"
    assert updated.phone == "111"
    assert updated.email == resume.email
  end

  test "Save and Update All Resumes applies the defaults to every owned resume", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)
    first = ResumesFixtures.resume_fixture(scope, %{full_name: "Old One"})
    second = ResumesFixtures.resume_fixture(scope, %{full_name: "Old Two"})

    other_scope = Scope.for_user(user_fixture())
    other = ResumesFixtures.resume_fixture(other_scope, %{full_name: "Other User"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> form("#user-config-form", %{
      "user_config" => %{
        "email" => "default@example.com",
        "full_name" => "Ada Lovelace",
        "headline" => "Engineer",
        "phone" => "555-0100",
        "location" => "",
        "linkedin_url" => "https://linkedin.example/ada"
      }
    })
    |> put_submitter("button[name=save_mode][value=update_all]")
    |> render_submit()

    assert has_element?(view, "#update-all-resumes-modal")

    assert has_element?(
             view,
             "#update-all-resumes-modal",
             "Blank values clear optional resume fields"
           )

    assert UserConfig.get_user_config(scope).email == nil
    assert Resumes.get_resume(scope, first.id).full_name == "Old One"
    assert Resumes.get_resume(scope, second.id).full_name == "Old Two"

    view |> element("#update-all-resumes-modal-confirm") |> render_click()

    refute has_element?(view, "#update-all-resumes-modal")
    assert has_element?(view, "#flash-info", "User Config saved. All resumes updated.")

    for resume <- [first, second] do
      updated = Resumes.get_resume(scope, resume.id)
      assert updated.email == "default@example.com"
      assert updated.full_name == "Ada Lovelace"
      assert updated.headline == "Engineer"
      assert updated.phone == "555-0100"
      assert updated.location == nil
      assert updated.linkedin_url == "https://linkedin.example/ada"
    end

    untouched = Resumes.get_resume(other_scope, other.id)
    assert untouched.full_name == "Other User"
    assert untouched.email == "candidate@example.com"
  end

  test "canceling the bulk update leaves config and resumes unchanged", %{conn: conn} do
    user = user_fixture()
    scope = Scope.for_user(user)
    resume = ResumesFixtures.resume_fixture(scope, %{full_name: "Existing Name", phone: "111"})

    assert {:ok, _config} = UserConfig.update_user_config(scope, %{full_name: "Old Default"})

    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    view
    |> form("#user-config-form", %{
      "user_config" => %{"full_name" => "New Default", "phone" => ""}
    })
    |> put_submitter("button[name=save_mode][value=update_all]")
    |> render_submit()

    assert has_element?(view, "#update-all-resumes-modal")
    view |> element("#update-all-resumes-modal-cancel") |> render_click()
    refute has_element?(view, "#update-all-resumes-modal")
    refute has_element?(view, "#flash-info", "All resumes updated.")

    assert UserConfig.get_user_config(scope).full_name == "Old Default"
    assert Resumes.get_resume(scope, resume.id).full_name == "Existing Name"
    assert Resumes.get_resume(scope, resume.id).phone == "111"

    view
    |> form("#user-config-form", %{
      "user_config" => %{"full_name" => "New Default", "phone" => ""}
    })
    |> put_submitter("button[name=save_mode][value=save]")
    |> render_submit()

    refute has_element?(view, "#update-all-resumes-modal")
    assert UserConfig.get_user_config(scope).full_name == "New Default"
    assert Resumes.get_resume(scope, resume.id).full_name == "Existing Name"
  end

  test "rejects an invalid default email", %{conn: conn} do
    user = user_fixture()
    {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/user-config")

    html =
      view
      |> form("#user-config-form", %{"user_config" => %{"email" => "not-an-email"}})
      |> render_submit()

    assert html =~ "must have the @ sign and no spaces"
    assert UserConfig.get_user_config(Scope.for_user(user)).email == nil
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
