defmodule TrackMyJobExWeb.MCP.ToolsTest do
  use TrackMyJobEx.DataCase, async: false

  import Phantom.Test

  alias TrackMyJobEx.AccountsFixtures
  alias TrackMyJobEx.JobApplicationsFixtures
  alias TrackMyJobEx.ResumesFixtures
  alias TrackMyJobEx.TagsFixtures
  alias TrackMyJobEx.UserConfig
  alias TrackMyJobExWeb.MCP.Router

  setup do
    Phantom.Test.start(router: Router)
    scope = AccountsFixtures.user_scope_fixture()
    other_scope = AccountsFixtures.user_scope_fixture()

    session =
      Phantom.Test.build_session(Router, assigns: %{scope: scope})

    %{
      session: session,
      scope: scope,
      other_scope: other_scope
    }
  end

  describe "applications" do
    test "documents Markdown source in the tool schemas", %{session: session} do
      resume_tool = Phantom.Router.get_tool(Router, session, "resumes_create")
      status_tool = Phantom.Router.get_tool(Router, session, "applications_change_status")
      resume_schema = Phantom.Tool.to_json(resume_tool).inputSchema
      status_schema = Phantom.Tool.to_json(status_tool).inputSchema
      create_application_tool = Phantom.Router.get_tool(Router, session, "applications_create")
      application_schema = Phantom.Tool.to_json(create_application_tool).inputSchema
      update_resume_tool = Phantom.Router.get_tool(Router, session, "resumes_update")
      update_application_tool = Phantom.Router.get_tool(Router, session, "applications_update")
      resume_update_schema = Phantom.Tool.to_json(update_resume_tool).inputSchema
      application_update_schema = Phantom.Tool.to_json(update_application_tool).inputSchema

      assert resume_schema.properties.body.description =~ "Markdown source"
      assert resume_schema.properties.body.description =~ "not HTML"
      assert resume_update_schema.properties.body.description =~ "Markdown source"
      assert status_schema.properties.notes.description =~ "Markdown source"
      assert status_schema.properties.notes.description =~ "not HTML"
      assert application_schema.properties.cover_letter.description =~ "Markdown source"
      assert application_schema.properties.cover_letter.description =~ "not HTML"
      assert application_update_schema.properties.cover_letter.description =~ "Markdown source"
      assert application_schema.properties.resume_id
      assert application_update_schema.properties.resume_id
      assert application_update_schema.properties.clear_resume
    end

    test "create returns the application with the default status", %{
      session: session
    } do
      result =
        call_tool(session, :applications_create, %{
          "position" => "Senior Engineer",
          "company_name" => "Acme Corp",
          "recruiter_name" => "Jane",
          "fit" => "moderate",
          "position_type" => "agency",
          "cover_letter" => "## Hello\n\n**Markdown**",
          "description" => "Build things",
          "job_posting_url" => "https://example.com/jobs/1",
          "tag_ids" => [],
          "new_tag_names" => ["remote", "elixir"]
        })

      assert not failed?(result)

      application = result.structuredContent["application"]
      assert application["position"] == "Senior Engineer"
      assert application["company_name"] == "Acme Corp"
      assert application["recruiter_name"] == "Jane"
      assert application["fit"] == "moderate"
      assert application["position_type"] == "agency"
      assert application["cover_letter"] == "## Hello\n\n**Markdown**"
      assert application["resume"] == nil

      assert application["application_url"] ==
               String.trim_trailing(TrackMyJobExWeb.Endpoint.url(), "/") <>
                 "/applications/#{application["id"]}"

      assert application["status"]["slug"] == "interested"
      assert application["tags"] |> Enum.map(& &1["name"]) |> Enum.sort() == ["elixir", "remote"]

      # history appended
      history =
        call_tool(session, :applications_status_history, %{"id" => application["id"]})

      assert history.structuredContent["history"] |> length() == 1
    end

    test "list, get, update, change status, and delete", %{session: session, scope: scope} do
      app = JobApplicationsFixtures.application_fixture(scope)
      tag = TagsFixtures.tag_fixture(scope, %{name: "remote"})

      # link tag through update
      result =
        call_tool(session, :applications_update, %{
          "id" => app.id,
          "position" => "Staff Engineer",
          "fit" => "good",
          "position_type" => "contract",
          "cover_letter" => "**Updated** letter",
          "tag_ids" => [tag.id]
        })

      assert not failed?(result)
      updated = result.structuredContent["application"]
      assert updated["position"] == "Staff Engineer"
      assert updated["fit"] == "good"
      assert updated["position_type"] == "contract"
      assert updated["cover_letter"] == "**Updated** letter"
      assert Enum.map(updated["tags"], & &1["id"]) == [tag.id]

      # get
      got = call_tool(session, :applications_get, %{"id" => app.id})
      assert got.structuredContent["application"]["position"] == "Staff Engineer"
      assert got.structuredContent["application"]["fit"] == "good"
      assert got.structuredContent["application"]["position_type"] == "contract"

      listed =
        call_tool(session, :applications_list, %{"position_type" => "contract"})

      assert Enum.map(listed.structuredContent["applications"], & &1["id"]) == [app.id]

      assert hd(listed.structuredContent["applications"])["application_url"] ==
               String.trim_trailing(TrackMyJobExWeb.Endpoint.url(), "/") <>
                 "/applications/#{app.id}"

      # change status
      statuses = call_tool(session, :statuses_list, %{})

      interviewing =
        Enum.find(statuses.structuredContent["statuses"], &(&1["slug"] == "interview"))

      assert interviewing

      changed =
        call_tool(session, :applications_change_status, %{
          "id" => app.id,
          "status" => "interview",
          "notes" => "**Great** call"
        })

      assert not failed?(changed)
      assert changed.structuredContent["application"]["status"]["slug"] == "interview"

      # history now has 2
      history = call_tool(session, :applications_status_history, %{"id" => app.id})
      assert length(history.structuredContent["history"]) == 2
      assert List.last(history.structuredContent["history"])["notes"] == "**Great** call"

      # list
      listed = call_tool(session, :applications_list, %{})
      assert Enum.any?(listed.structuredContent["applications"], &(&1["id"] == app.id))

      # delete
      deleted = call_tool(session, :applications_delete, %{"id" => app.id})
      assert deleted.structuredContent["deleted"] == true

      # get now not found
      missing = call_tool(session, :applications_get, %{"id" => app.id})
      assert failed?(missing)
    end

    test "omitting tag_ids preserves linked tags", %{session: session, scope: scope} do
      app = JobApplicationsFixtures.application_fixture(scope)
      tag = TagsFixtures.tag_fixture(scope, %{name: "remote"})

      call_tool(session, :applications_update, %{"id" => app.id, "tag_ids" => [tag.id]})

      result =
        call_tool(session, :applications_update, %{"id" => app.id, "position" => "Renamed"})

      assert not failed?(result)
      assert Enum.map(result.structuredContent["application"]["tags"], & &1["id"]) == [tag.id]
    end

    test "creates and updates an application resume link", %{
      session: session,
      scope: scope
    } do
      resume = ResumesFixtures.resume_fixture(scope, %{title: "Backend resume"})

      created =
        call_tool(session, :applications_create, %{
          "position" => "Engineer",
          "company_name" => "Acme",
          "resume_id" => resume.id
        })

      assert not failed?(created)
      application = created.structuredContent["application"]
      assert application["resume"] == %{"id" => resume.id, "title" => "Backend resume"}

      changed_resume = ResumesFixtures.resume_fixture(scope, %{title: "Platform resume"})

      updated =
        call_tool(session, :applications_update, %{
          "id" => application["id"],
          "resume_id" => changed_resume.id
        })

      assert not failed?(updated)

      assert updated.structuredContent["application"]["resume"] ==
               %{"id" => changed_resume.id, "title" => "Platform resume"}

      preserved =
        call_tool(session, :applications_update, %{
          "id" => application["id"],
          "position" => "Staff Engineer"
        })

      assert not failed?(preserved)
      assert preserved.structuredContent["application"]["resume"]["id"] == changed_resume.id

      unlinked =
        call_tool(session, :applications_update, %{
          "id" => application["id"],
          "clear_resume" => true
        })

      assert not failed?(unlinked)
      assert unlinked.structuredContent["application"]["resume"] == nil
    end

    test "rejects another user's resume without changing the application", %{
      session: session,
      scope: scope,
      other_scope: other_scope
    } do
      application = JobApplicationsFixtures.application_fixture(scope)
      own_resume = ResumesFixtures.resume_fixture(scope)
      other_resume = ResumesFixtures.resume_fixture(other_scope)

      linked =
        call_tool(session, :applications_update, %{
          "id" => application.id,
          "resume_id" => own_resume.id
        })

      assert not failed?(linked)

      rejected =
        call_tool(session, :applications_update, %{
          "id" => application.id,
          "resume_id" => other_resume.id,
          "position" => "Must not be applied"
        })

      assert failed?(rejected)

      persisted = TrackMyJobEx.JobApplications.get_application(scope, application.id)
      assert persisted.position == application.position
      assert persisted.resume_id == own_resume.id

      rejected_create =
        call_tool(session, :applications_create, %{
          "position" => "Engineer",
          "company_name" => "Acme",
          "resume_id" => other_resume.id
        })

      assert failed?(rejected_create)
    end

    test "tag_ids [] clears linked tags", %{session: session, scope: scope} do
      app = JobApplicationsFixtures.application_fixture(scope)
      tag = TagsFixtures.tag_fixture(scope, %{name: "remote"})

      call_tool(session, :applications_update, %{"id" => app.id, "tag_ids" => [tag.id]})

      result = call_tool(session, :applications_update, %{"id" => app.id, "tag_ids" => []})
      assert not failed?(result)
      assert result.structuredContent["application"]["tags"] == []
    end

    test "rejects another user's tag ids", %{
      session: session,
      scope: scope,
      other_scope: other_scope
    } do
      app = JobApplicationsFixtures.application_fixture(scope)
      other_tag = TagsFixtures.tag_fixture(other_scope, %{name: "private"})

      result =
        call_tool(session, :applications_update, %{
          "id" => app.id,
          "tag_ids" => [other_tag.id]
        })

      assert failed?(result)
    end

    test "rejects an invalid status slug", %{session: session, scope: scope} do
      app = JobApplicationsFixtures.application_fixture(scope)

      result =
        call_tool(session, :applications_change_status, %{
          "id" => app.id,
          "status" => "nope"
        })

      assert failed?(result)
    end

    test "rejects a same-status change", %{session: session, scope: scope} do
      app = JobApplicationsFixtures.application_fixture(scope)

      result =
        call_tool(session, :applications_change_status, %{
          "id" => app.id,
          "status" => "interested"
        })

      assert failed?(result)
    end

    test "returns not found for another user's application", %{
      session: session,
      other_scope: other_scope
    } do
      other_app = JobApplicationsFixtures.application_fixture(other_scope)

      result = call_tool(session, :applications_get, %{"id" => other_app.id})
      assert failed?(result)
    end

    test "validates required fields", %{session: session} do
      result = call_tool(session, :applications_create, %{})

      assert failed?(result)
    end
  end

  describe "resumes" do
    test "create, get, update, list, delete", %{session: session, scope: scope} do
      result =
        call_tool(session, :resumes_create, %{
          "title" => "Backend resume",
          "body" => "Experience",
          "email" => "candidate@example.com",
          "new_tag_names" => ["remote"]
        })

      assert not failed?(result)
      resume = result.structuredContent["resume"]
      assert resume["title"] == "Backend resume"
      assert resume["body"] == "Experience"
      assert resume["email"] == "candidate@example.com"
      assert resume["tags"] |> Enum.map(& &1["name"]) == ["remote"]

      # email prefilled from account when omitted
      prefilled =
        call_tool(session, :resumes_create, %{
          "title" => "Second",
          "body" => "Body"
        })

      assert prefilled.structuredContent["resume"]["email"] == scope.user.email

      # get
      got = call_tool(session, :resumes_get, %{"id" => resume["id"]})
      assert got.structuredContent["resume"]["body"] == "Experience"

      # update with omitted tags preserves
      updated =
        call_tool(session, :resumes_update, %{
          "id" => resume["id"],
          "title" => "Backend resume v2",
          "tag_ids" => []
        })

      assert not failed?(updated)
      assert updated.structuredContent["resume"]["title"] == "Backend resume v2"
      assert updated.structuredContent["resume"]["tags"] == []

      # list
      listed = call_tool(session, :resumes_list, %{})
      assert Enum.any?(listed.structuredContent["resumes"], &(&1["id"] == resume["id"]))

      # delete
      deleted = call_tool(session, :resumes_delete, %{"id" => resume["id"]})
      assert deleted.structuredContent["deleted"] == true

      missing = call_tool(session, :resumes_get, %{"id" => resume["id"]})
      assert failed?(missing)
    end

    test "returns not found for another user's resume", %{
      session: session,
      other_scope: other_scope
    } do
      other_resume = ResumesFixtures.resume_fixture(other_scope)

      result = call_tool(session, :resumes_get, %{"id" => other_resume.id})
      assert failed?(result)
    end

    test "validates required fields", %{session: session} do
      result = call_tool(session, :resumes_create, %{})
      assert failed?(result)
    end
  end

  describe "reference data" do
    test "account_get returns the authenticated identity", %{session: session, scope: scope} do
      result = call_tool(session, :account_get, %{})

      assert not failed?(result)

      assert result.structuredContent == %{
               "id" => scope.user.id,
               "email" => scope.user.email,
               "full_name" => nil,
               "headline" => nil,
               "phone" => nil,
               "location" => nil,
               "linkedin_url" => nil,
               "github_url" => nil,
               "portfolio_url" => nil
             }
    end

    test "account_get returns saved profile fields and config email", %{
      session: session,
      scope: scope
    } do
      attrs = %{
        email: "profile@example.com",
        full_name: "Alex Candidate",
        headline: "Staff Engineer",
        phone: "+1 555 0100",
        location: "Remote",
        linkedin_url: "https://linkedin.com/in/alex",
        github_url: "https://github.com/alex",
        portfolio_url: "https://alex.example.com",
        custom_css: "body { color: black; }"
      }

      assert {:ok, _config} = UserConfig.update_user_config(scope, attrs)

      result = call_tool(session, :account_get, %{})

      assert not failed?(result)

      assert result.structuredContent == %{
               "id" => scope.user.id,
               "email" => attrs.email,
               "full_name" => attrs.full_name,
               "headline" => attrs.headline,
               "phone" => attrs.phone,
               "location" => attrs.location,
               "linkedin_url" => attrs.linkedin_url,
               "github_url" => attrs.github_url,
               "portfolio_url" => attrs.portfolio_url
             }
    end

    test "account_get keeps account email when saved config email is blank", %{
      session: session,
      scope: scope
    } do
      assert {:ok, _config} =
               UserConfig.update_user_config(scope, %{email: " ", headline: "Engineer"})

      result = call_tool(session, :account_get, %{})
      assert result.structuredContent["email"] == scope.user.email
      assert result.structuredContent["headline"] == "Engineer"
    end

    test "account_get only returns the current session's profile", %{
      session: session,
      scope: scope,
      other_scope: other_scope
    } do
      assert {:ok, _config} =
               UserConfig.update_user_config(scope, %{headline: "My headline"})

      assert {:ok, _config} =
               UserConfig.update_user_config(other_scope, %{
                 email: "private@example.com",
                 headline: "Private headline",
                 phone: "555-9999"
               })

      other_session = Phantom.Test.build_session(Router, assigns: %{scope: other_scope})
      mine = call_tool(session, :account_get, %{}).structuredContent
      theirs = call_tool(other_session, :account_get, %{}).structuredContent

      assert mine["id"] == scope.user.id
      assert mine["email"] == scope.user.email
      assert mine["headline"] == "My headline"
      assert mine["phone"] == nil
      assert theirs["id"] == other_scope.user.id
      assert theirs["email"] == "private@example.com"
      assert theirs["headline"] == "Private headline"
      assert theirs["phone"] == "555-9999"
    end

    test "tags_list and statuses_list", %{session: session, scope: scope} do
      tag = TagsFixtures.tag_fixture(scope, %{name: "remote"})

      tags = call_tool(session, :tags_list, %{})
      assert Enum.any?(tags.structuredContent["tags"], &(&1["id"] == tag.id))

      statuses = call_tool(session, :statuses_list, %{})
      slugs = Enum.map(statuses.structuredContent["statuses"], & &1["slug"])
      assert "interested" in slugs
      assert "applied" in slugs
      assert "not_pursuing" in slugs
    end
  end

  def failed?({:jsonrpc_error, _}), do: true
  def failed?(%{isError: true}), do: true
  def failed?(%{error: _}), do: true
  def failed?(_), do: false

  # (uses Phantom.Test.call_tool/3 directly)
end
