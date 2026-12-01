defmodule TrackMyJobEx.AccountsTimeZoneTest do
  use TrackMyJobEx.DataCase

  alias TrackMyJobEx.Accounts
  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.Repo

  import TrackMyJobEx.AccountsFixtures

  describe "update_user_time_zone/2" do
    test "stores a valid IANA time zone for the scoped user" do
      user = user_fixture()

      assert {:ok, updated_user} =
               Accounts.update_user_time_zone(Scope.for_user(user), "America/Los_Angeles")

      assert updated_user.time_zone == "America/Los_Angeles"
      assert Repo.get!(TrackMyJobEx.Accounts.User, user.id).time_zone == "America/Los_Angeles"
    end

    test "rejects an invalid time zone" do
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user_time_zone(Scope.for_user(user), "Not/A_Zone")

      assert %{time_zone: ["is not a valid time zone"]} = errors_on(changeset)
    end

    test "only updates the user in the provided scope" do
      user = user_fixture()
      other_user = user_fixture()

      assert {:ok, _updated_user} =
               Accounts.update_user_time_zone(Scope.for_user(user), "Europe/Paris")

      assert Repo.get!(TrackMyJobEx.Accounts.User, user.id).time_zone == "Europe/Paris"
      assert Repo.get!(TrackMyJobEx.Accounts.User, other_user.id).time_zone == nil
    end
  end
end
