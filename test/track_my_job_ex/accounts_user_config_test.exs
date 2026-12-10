defmodule TrackMyJobEx.AccountsUserConfigTest do
  use TrackMyJobEx.DataCase, async: false

  alias TrackMyJobEx.Accounts
  alias TrackMyJobEx.AccountsFixtures
  alias TrackMyJobEx.Resumes
  alias TrackMyJobEx.ResumesFixtures
  alias TrackMyJobEx.UserConfig

  setup do
    %{scope: AccountsFixtures.user_scope_fixture()}
  end

  test "returns an empty config scoped to the caller without persisting it", %{scope: scope} do
    config = UserConfig.get_user_config(scope)

    assert config.user_id == scope.user.id
    assert config.id == nil
  end

  test "persists normalized profile values and isolates each user", %{scope: scope} do
    other_scope = AccountsFixtures.user_scope_fixture()

    assert {:ok, config} =
             UserConfig.update_user_config(scope, %{
               full_name: "  Ada Lovelace ",
               headline: " Engineer ",
               linkedin_url: " https://linkedin.example/ada "
             })

    assert config.full_name == "Ada Lovelace"
    assert config.headline == "Engineer"
    assert config.linkedin_url == "https://linkedin.example/ada"
    assert UserConfig.get_user_config(other_scope).full_name == nil

    assert {:ok, _} = UserConfig.update_user_config(other_scope, %{full_name: "Other"})
    assert UserConfig.get_user_config(scope).full_name == "Ada Lovelace"
  end

  test "requires absolute HTTP(S) profile URLs with hosts", %{scope: scope} do
    assert {:error, changeset} =
             UserConfig.update_user_config(scope, %{github_url: "javascript:alert(1)"})

    assert {"must be an absolute http or https URL with a host", _} =
             changeset.errors[:github_url]
  end

  test "persists and validates the default email", %{scope: scope} do
    assert {:ok, config} =
             UserConfig.update_user_config(scope, %{email: " candidate@example.com "})

    assert config.email == "candidate@example.com"

    assert {:error, changeset} = UserConfig.update_user_config(scope, %{email: "not-an-email"})
    assert changeset.errors[:email]
  end

  test "update_user_config_and_resumes/2 applies shared fields to every owned resume", %{
    scope: scope
  } do
    first = ResumesFixtures.resume_fixture(scope, %{full_name: "Old One", phone: "111"})

    second =
      ResumesFixtures.resume_fixture(scope, %{
        full_name: "Old Two",
        phone: "222",
        location: "Old location"
      })

    other_scope = AccountsFixtures.user_scope_fixture()

    other =
      ResumesFixtures.resume_fixture(other_scope, %{
        full_name: "Other User",
        email: "other@example.com"
      })

    assert {:ok, config} =
             UserConfig.update_user_config_and_resumes(scope, %{
               email: "default@example.com",
               full_name: "Ada Lovelace",
               headline: "Engineer",
               phone: "555-0100",
               location: "",
               linkedin_url: "https://linkedin.example/ada",
               custom_css: ".print-document { font-size: 10pt; }"
             })

    assert config.email == "default@example.com"
    assert UserConfig.get_user_config(scope).full_name == "Ada Lovelace"
    assert UserConfig.get_user_config(scope).custom_css == ".print-document { font-size: 10pt; }"

    for resume <- [first, second] do
      updated = Resumes.get_resume(scope, resume.id)
      assert updated.email == "default@example.com"
      assert updated.full_name == "Ada Lovelace"
      assert updated.headline == "Engineer"
      assert updated.phone == "555-0100"
      assert updated.location == nil
      assert updated.linkedin_url == "https://linkedin.example/ada"
      assert updated.github_url == nil
    end

    untouched = Resumes.get_resume(other_scope, other.id)
    assert untouched.full_name == "Other User"
    assert untouched.email == "other@example.com"
  end

  test "update_user_config_and_resumes/2 falls back to the account email when blank", %{
    scope: scope
  } do
    resume = ResumesFixtures.resume_fixture(scope, %{email: "custom@example.com"})

    assert {:ok, _config} =
             UserConfig.update_user_config_and_resumes(scope, %{email: "", full_name: "Ada"})

    assert Resumes.get_resume(scope, resume.id).email == scope.user.email
  end

  test "rejects oversized CSS and external-resource loading", %{scope: scope} do
    for css <- [
          String.duplicate("a", 10_001),
          "@import url(https://example.com/style.css);",
          ".resume { background: url(https://example.com/image.png); }",
          ".resume { background: image-set(\"https://example.com/a.png\" 1x); }",
          "</style><script>alert(1)</script>"
        ] do
      assert {:error, changeset} = UserConfig.update_user_config(scope, %{custom_css: css})
      assert changeset.errors[:custom_css]
    end
  end

  test "accepts CSS child combinators", %{scope: scope} do
    css = "#print-resume-body.markdown-content > :first-child { margin-top: 0; }"

    assert {:ok, config} = UserConfig.update_user_config(scope, %{custom_css: css})
    assert Accounts.UserConfig.safe_print_css(config) == css
  end

  test "accepts local CSS, resets it, and omits tampered unsafe CSS from rendering", %{
    scope: scope
  } do
    css = ".print-document { font-size: 10pt; }"
    assert {:ok, config} = UserConfig.update_user_config(scope, %{custom_css: css})
    assert Accounts.UserConfig.safe_print_css(config) == css

    assert {:ok, reset} = UserConfig.reset_print_css(scope)
    assert reset.custom_css == nil
    assert Accounts.UserConfig.safe_print_css(reset) == nil

    tampered = %{reset | custom_css: "a { background: url(https://bad.example); }"}
    assert Accounts.UserConfig.safe_print_css(tampered) == nil
  end
end
