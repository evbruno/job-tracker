defmodule TrackMyJobExWeb.AdminLiveTest do
  use TrackMyJobExWeb.ConnCase

  import Phoenix.LiveViewTest
  import TrackMyJobEx.AccountsFixtures

  alias TrackMyJobEx.Accounts
  alias TrackMyJobEx.Accounts.Scope

  describe "admin access" do
    test "redirects non-admin users", %{conn: conn} do
      user = user_fixture()

      {:error, {:live_redirect, %{to: "/"}}} =
        conn |> log_in_user(user) |> live(~p"/admin")
    end

    test "admin users can view the page", %{conn: conn} do
      user = user_fixture(%{is_admin: true})

      {:ok, view, _html} = conn |> log_in_user(user) |> live(~p"/admin")

      assert has_element?(view, "#create-user")
      assert has_element?(view, "#new-user-temporary-password")
    end

    test "admin can create and toggle temporary-password users", %{conn: conn} do
      admin = user_fixture(%{is_admin: true})
      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin")

      view
      |> form("#create-user-form",
        user: %{
          email: "temporary@example.com",
          password: "a valid temporary password",
          temporary_password: "true"
        }
      )
      |> render_submit()

      user = TrackMyJobEx.Accounts.get_user_by_email("temporary@example.com")
      assert user.temporary_password
      assert has_element?(view, "#user-temporary-password-badge-#{user.id}")

      view |> element("#toggle-temporary-password-#{user.id}") |> render_click()
      refute TrackMyJobEx.Accounts.get_user_by_email(user.email).temporary_password
    end

    test "shows validation errors and can promote, then delete, a user", %{conn: conn} do
      admin = user_fixture(%{is_admin: true})
      target = user_fixture()

      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin")
      assert has_element?(view, "#user-#{target.id}")

      view
      |> form("#create-user-form",
        user: %{email: "not-an-email", password: ""}
      )
      |> render_submit()

      assert has_element?(view, "#flash-error")
      assert has_element?(view, "#create-user-form")

      view |> element("#toggle-admin-#{target.id}") |> render_click()
      assert has_element?(view, "#user-admin-badge-#{target.id}")

      view |> element("#delete-user-#{target.id}") |> render_click()
      assert has_element?(view, "#delete-user-modal")
      view |> element("#delete-user-modal-cancel") |> render_click()
      refute has_element?(view, "#delete-user-modal")

      view |> element("#delete-user-#{target.id}") |> render_click()
      view |> element("#delete-user-modal-confirm") |> render_click()

      refute has_element?(view, "#user-#{target.id}")
      assert has_element?(view, "#flash-info", "User deleted.")
    end

    test "handles unknown user ids without changing account state", %{conn: conn} do
      admin = user_fixture(%{is_admin: true})
      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin")

      view |> render_click("toggle_admin", %{"id" => "not-an-id"})
      assert has_element?(view, "#flash-error", "User not found.")

      view |> render_click("prompt_delete", %{"id" => "not-an-id"})
      assert has_element?(view, "#flash-error", "User not found.")

      view |> render_click("toggle_temporary_password", %{"id" => "not-an-id"})
      assert has_element?(view, "#flash-error", "User not found.")
    end

    test "prevents deleting the current administrator", %{conn: conn} do
      admin = user_fixture(%{is_admin: true})
      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin")

      view |> element("#delete-user-#{admin.id}") |> render_click()
      view |> element("#delete-user-modal-confirm") |> render_click()

      assert has_element?(view, "#user-#{admin.id}")
      assert has_element?(view, "#flash-error", "You cannot delete your own account.")
    end
  end

  describe "admin token management" do
    test "redirects non-admin users", %{conn: conn} do
      user = user_fixture()

      assert {:error, {:live_redirect, %{to: "/"}}} =
               conn |> log_in_user(user) |> live(~p"/admin/tokens")
    end

    test "creates, dismisses, and confirmation-revokes a token for another user", %{
      conn: conn
    } do
      admin = user_fixture(%{is_admin: true})
      target = user_fixture()

      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin/tokens")

      view
      |> form("#create-admin-mcp-token-form",
        token: %{user_id: target.id, name: "CI token", expires_in: "14"}
      )
      |> render_submit()

      assert has_element?(view, "#new-admin-mcp-token")
      assert has_element?(view, "#admin-mcp-tokens-empty") == false

      token =
        Accounts.list_mcp_tokens(Scope.for_user(target)) |> List.first()

      assert token.name == "CI token"
      assert token.expires_at
      assert has_element?(view, "#admin-mcp-token-#{token.id}")

      view |> element("#dismiss-new-admin-mcp-token") |> render_click()
      refute has_element?(view, "#new-admin-mcp-token")

      view |> element("#revoke-admin-mcp-token-#{token.id}") |> render_click()
      assert has_element?(view, "#revoke-admin-mcp-token-modal")
      view |> element("#revoke-admin-mcp-token-modal-cancel") |> render_click()
      assert has_element?(view, "#admin-mcp-token-#{token.id}")

      view |> element("#revoke-admin-mcp-token-#{token.id}") |> render_click()
      view |> element("#revoke-admin-mcp-token-modal-confirm") |> render_click()
      refute has_element?(view, "#admin-mcp-token-#{token.id}")
      assert has_element?(view, "#admin-mcp-tokens-empty")

      render_click(view, "prompt_delete", %{"id" => "missing"})
      assert has_element?(view, "#flash-error", "Token not found.")
    end

    test "renders validation errors and rejects unknown users", %{conn: conn} do
      admin = user_fixture(%{is_admin: true})
      target = user_fixture()
      {:ok, view, _html} = conn |> log_in_user(admin) |> live(~p"/admin/tokens")

      view
      |> form("#create-admin-mcp-token-form",
        token: %{user_id: target.id, name: "  ", expires_in: "0"}
      )
      |> render_submit()

      assert has_element?(view, "#flash-error")
      assert has_element?(view, "#create-admin-mcp-token-form")

      render_submit(view, "create", %{
        "token" => %{"user_id" => "-1", "name" => "Unknown owner", "expires_in" => "invalid"}
      })

      assert has_element?(view, "#flash-error", "User not found.")
    end
  end
end
