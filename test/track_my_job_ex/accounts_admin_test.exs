defmodule TrackMyJobEx.AccountsAdminTest do
  use TrackMyJobEx.DataCase, async: false

  alias TrackMyJobEx.Accounts
  alias TrackMyJobEx.Accounts.{MCPToken, Scope}
  alias TrackMyJobEx.AccountsFixtures
  alias TrackMyJobEx.Repo

  setup do
    admin = AccountsFixtures.user_fixture(%{is_admin: true})
    user = AccountsFixtures.user_fixture()

    %{
      admin: admin,
      admin_scope: Scope.for_user(admin),
      user: user,
      user_scope: Scope.for_user(user)
    }
  end

  test "lists users only for administrators and orders them by email", %{
    admin_scope: admin_scope,
    user_scope: user_scope
  } do
    assert {:ok, users} = Accounts.list_users(admin_scope)
    assert Enum.map(users, & &1.email) == Enum.sort(Enum.map(users, & &1.email))
    assert {:error, :unauthorized} = Accounts.list_users(user_scope)
  end

  test "admin user creation honors string flags and validates attributes", %{
    admin_scope: admin_scope,
    user_scope: user_scope
  } do
    assert {:ok, created} =
             Accounts.create_user(admin_scope, %{
               "email" => "created-admin@example.com",
               "password" => "a valid admin password",
               "is_admin" => "true",
               "temporary_password" => "true"
             })

    assert created.is_admin
    assert created.temporary_password

    assert {:error, changeset} = Accounts.create_user(admin_scope, %{"email" => "invalid"})

    assert %{email: ["must have the @ sign and no spaces"], password: ["can't be blank"]} =
             errors_on(changeset)

    assert {:error, :unauthorized} = Accounts.create_user(user_scope, %{})
  end

  test "deletes other users but rejects self, invalid, missing, and non-admin requests", %{
    admin: admin,
    admin_scope: admin_scope,
    user: user,
    user_scope: user_scope
  } do
    assert {:error, :cannot_delete_self} = Accounts.delete_user(admin_scope, admin.id)
    assert {:error, :not_found} = Accounts.delete_user(admin_scope, "invalid")
    assert {:error, :not_found} = Accounts.delete_user(admin_scope, -1)
    assert {:error, :unauthorized} = Accounts.delete_user(user_scope, admin.id)
    assert {:ok, deleted} = Accounts.delete_user(admin_scope, user.id)
    assert deleted.id == user.id
    assert is_nil(Repo.get(TrackMyJobEx.Accounts.User, user.id))
  end

  test "sets administrator and temporary-password flags with guarded errors", %{
    admin_scope: admin_scope,
    user: user,
    user_scope: user_scope
  } do
    assert {:ok, promoted} = Accounts.set_user_admin(admin_scope, user.id, true)
    assert promoted.is_admin
    assert {:ok, demoted} = Accounts.set_user_admin(admin_scope, user.id, false)
    refute demoted.is_admin

    assert {:ok, flagged} = Accounts.set_user_temporary_password(admin_scope, user.id, true)
    assert flagged.temporary_password
    assert {:ok, cleared} = Accounts.set_user_temporary_password(admin_scope, user.id, false)
    refute cleared.temporary_password

    assert {:error, :not_found} = Accounts.set_user_admin(admin_scope, "bad-id", true)
    assert {:error, :not_found} = Accounts.set_user_temporary_password(admin_scope, -1, true)
    assert {:error, :unauthorized} = Accounts.set_user_admin(user_scope, user.id, true)

    assert {:error, :unauthorized} =
             Accounts.set_user_temporary_password(user_scope, user.id, true)
  end

  test "admin token operations list, create, and revoke tokens for any user", %{
    admin_scope: admin_scope,
    user: user,
    user_scope: user_scope
  } do
    assert {:ok, token, plaintext} =
             Accounts.create_mcp_token_for_user(admin_scope, user.id, %{"name" => "Admin-created"})

    assert token.user_id == user.id
    assert {:ok, [%MCPToken{user: %{id: user_id}}]} = Accounts.list_all_mcp_tokens(admin_scope)
    assert user_id == user.id
    assert {:error, :unauthorized} = Accounts.list_all_mcp_tokens(user_scope)
    assert {:error, :unauthorized} = Accounts.create_mcp_token_for_user(user_scope, user.id, %{})
    assert {:error, :not_found} = Accounts.create_mcp_token_for_user(admin_scope, "invalid", %{})
    assert {:error, :not_found} = Accounts.create_mcp_token_for_user(admin_scope, -1, %{})

    assert {:ok, _deleted} = Accounts.revoke_mcp_token(admin_scope, token.id)
    assert :error = Accounts.get_user_by_mcp_token(plaintext)
    assert {:error, :not_found} = Accounts.revoke_mcp_token(admin_scope, "invalid")
  end
end
