defmodule TrackMyJobEx.JobApplications do
  @moduledoc """
  The JobApplications context.

  All functions that read or write user-owned data take a
  `TrackMyJobEx.Accounts.Scope` as their first argument and scope every query by
  `scope.user.id`. Another user's identifiers behave as "not found".

  Statuses are predefined global data seeded by a migration and are read-only.
  Applications are created with the default `Interested` status and an initial
  history record. Every later status change updates the application and appends
  a history record in one transaction. History is append-only: there are no
  update or delete functions for individual history rows.
  """

  import Ecto.Query, warn: false

  alias TrackMyJobEx.Accounts.Scope
  alias TrackMyJobEx.JobApplications.ApplicationStatusHistory
  alias TrackMyJobEx.JobApplications.ApplicationTag
  alias TrackMyJobEx.JobApplications.JobApplication
  alias TrackMyJobEx.JobApplications.Status
  alias TrackMyJobEx.JobApplications.StatusChange
  alias TrackMyJobEx.Repo
  alias TrackMyJobEx.Resumes.Resume
  alias TrackMyJobEx.Tags
  alias TrackMyJobEx.Tags.Tag

  @page_size 25
  @sort_fields ~w(start_date created updated)
  @sort_directions ~w(asc desc)

  ## Statuses (shared, read-only)

  @doc """
  Lists the predefined statuses in display order.
  """
  def list_statuses do
    Repo.all(from status in Status, order_by: [asc: status.position])
  end

  @doc """
  Gets a predefined status by id.
  """
  def get_status(id) do
    case cast_id(id) do
      {:ok, id} -> Repo.get(Status, id)
      :error -> nil
    end
  end

  @doc """
  Gets a predefined status by its stable slug.
  """
  def get_status_by_slug(slug) when is_binary(slug) do
    Repo.get_by(Status, slug: slug)
  end

  @doc """
  Returns the default status for new applications (`Interested`).
  """
  def default_status do
    case get_status_by_slug("interested") do
      nil -> raise "the Interested status is missing; run the database migrations"
      status -> status
    end
  end

  ## Suggestions

  @doc """
  Lists the distinct company names from the scope's own applications.

  Comparison is case-insensitive while the first entered casing is preserved.
  Results are sorted case-insensitively.
  """
  def list_company_suggestions(%Scope{} = scope) do
    list_suggestions(scope, :company_name)
  end

  @doc """
  Lists the distinct recruiter names from the scope's own applications.

  Comparison is case-insensitive while the first entered casing is preserved.
  Results are sorted case-insensitively.
  """
  def list_recruiter_suggestions(%Scope{} = scope) do
    list_suggestions(scope, :recruiter_name)
  end

  ## Applications

  @doc """
  Lists applications owned by the scope, most recently created first.
  """
  def list_applications(%Scope{} = scope) do
    from(application in JobApplication,
      where: application.user_id == ^scope.user.id,
      order_by: [desc: application.inserted_at, desc: application.id],
      preload: [:status, :tags, :resume]
    )
    |> Repo.all()
  end

  @doc """
  Returns the number of applications shown per listing page.
  """
  def page_size, do: @page_size

  @doc """
  Lists applications for the scope with search, filters, sorting, and pagination.

  `params` is a string- or atom-keyed map, usually the URL query string:

    * `"q"` - case-insensitive partial match on position title or company name
    * `"status"` - a status slug
    * `"company"` - exact company name, matched case-insensitively
    * `"recruiter"` - exact recruiter name, matched case-insensitively
    * `"tags"` - tag ids as a list or comma-separated string; all must be linked
    * `"sort"` - `"start_date"` (default), `"created"`, or `"updated"`
    * `"direction"` - `"desc"` (default) or `"asc"`
    * `"page"` - 1-based page number

  Filters combine with `AND` and multiple tags use `AND` semantics. Unknown or
  invalid values are ignored. Another user's tag ids are ignored and never widen
  the result set. Only the scope's own applications are returned.

  Returns a map with `:entries`, `:total_count`, `:page`, `:total_pages`,
  `:page_size`, `:filters`, and `:filtered?`.
  """
  def list_applications_filtered(%Scope{} = scope, params \\ %{}) when is_map(params) do
    params = normalize_param_keys(params)
    filters = normalize_filters(scope, params)
    base_query = filtered_query(scope, filters)
    total_count = Repo.aggregate(base_query, :count, :id)
    total_pages = max(div(total_count + @page_size - 1, @page_size), 1)
    page = min(normalize_page(Map.get(params, "page")), total_pages)
    offset = (page - 1) * @page_size

    entries =
      base_query
      |> order_by_sort(filters.sort, filters.direction)
      |> limit(@page_size)
      |> offset(^offset)
      |> preload([:status, :tags, :resume])
      |> Repo.all()

    %{
      entries: entries,
      total_count: total_count,
      page: page,
      total_pages: total_pages,
      page_size: @page_size,
      filters: filters,
      filtered?: filters_active?(filters)
    }
  end

  @doc """
  Normalizes listing parameters into the filter map used by
  `list_applications_filtered/2`.

   Unknown values fall back to the defaults (no filter, start date, descending).
  Tag ids that do not belong to the scope are dropped.
  """
  def normalize_filters(%Scope{} = scope, params) when is_map(params) do
    params = normalize_param_keys(params)

    %{
      q: normalize_text(Map.get(params, "q")),
      status: normalize_status(Map.get(params, "status")),
      company: normalize_text(Map.get(params, "company")),
      recruiter: normalize_text(Map.get(params, "recruiter")),
      fit: normalize_fit(Map.get(params, "fit")),
      position_type: normalize_position_type(Map.get(params, "position_type")),
      tags: normalize_tag_ids(scope, Map.get(params, "tags")),
      archived: normalize_archived(Map.get(params, "archived")),
      sort: normalize_sort(Map.get(params, "sort")),
      direction: normalize_direction(Map.get(params, "direction"))
    }
  end

  @doc """
  Returns the values available in the application list filter controls.

  Statuses are global; companies, recruiters, and tags come only from the
  scope's own applications.
  """
  def filter_options(%Scope{} = scope) do
    %{
      statuses: list_statuses(),
      companies: list_company_suggestions(scope),
      recruiters: list_recruiter_suggestions(scope),
      tags: list_tags_by_application_usage(scope)
    }
  end

  defp list_tags_by_application_usage(%Scope{} = scope) do
    Repo.all(
      from(tag in Tag,
        left_join: application_tag in ApplicationTag,
        on: application_tag.tag_id == tag.id,
        left_join: application in JobApplication,
        on:
          application.id == application_tag.application_id and
            application.user_id == ^scope.user.id,
        where: tag.user_id == ^scope.user.id,
        group_by: tag.id,
        order_by: [
          desc: count(application.id),
          asc: fragment("lower(?)", tag.name),
          asc: tag.name
        ]
      )
    )
  end

  @doc """
  Gets an application owned by the scope, or `nil`.

  Another user's application id returns `nil`.
  """
  def get_application(%Scope{} = scope, id) do
    case cast_id(id) do
      {:ok, id} ->
        Repo.one(
          from(application in JobApplication,
            where: application.id == ^id and application.user_id == ^scope.user.id,
            preload: [:status, :tags, :resume]
          )
        )

      :error ->
        nil
    end
  end

  @doc """
  Gets an application owned by the scope, raising `Ecto.NoResultsError` otherwise.
  """
  def get_application!(%Scope{} = scope, id) do
    case get_application(scope, id) do
      nil -> raise Ecto.NoResultsError, queryable: JobApplication
      application -> application
    end
  end

  @doc """
  Builds a changeset for a new application owned by the scope.

  `user_id` and the default `Interested` status are assigned here and never
  accepted from the caller's attributes.
  """
  def new_application_changeset(%Scope{} = scope, attrs \\ %{}) when is_map(attrs) do
    %JobApplication{user_id: scope.user.id, status_id: default_status().id}
    |> JobApplication.changeset(attrs)
    |> validate_resume_ownership(scope)
  end

  @doc """
  Creates an application for the scope with the default `Interested` status.

  `user_id` and `status_id` are derived here and never accepted from the
  caller's attributes. The initial `Interested` history record is inserted in
  the same transaction, so an application is never persisted without its first
  history entry.
  """
  def create_application(%Scope{} = scope, attrs) when is_map(attrs) do
    scope
    |> new_application_changeset(attrs)
    |> insert_application_with_initial_history()
  end

  @doc """
  Creates an application and links existing and inline-created tags atomically.

  `tag_ids` must belong to the scope. `new_tag_names` are trimmed and reused
  case-insensitively when a matching tag already exists. The initial
  `Interested` history record is created in the same transaction. Any invalid
  tag rolls back the whole operation so no partial application or history is
  left behind.
  """
  def create_application_with_tags(%Scope{} = scope, attrs, tag_ids \\ [], new_tag_names \\ []) do
    changeset = new_application_changeset(scope, attrs)

    Ecto.Multi.new()
    |> put_application_and_initial_history(changeset)
    |> Ecto.Multi.run(:tags, fn _repo, %{application: application} ->
      with {:ok, tags} <- resolve_tags(scope, tag_ids, new_tag_names),
           :ok <- link_tags(application, tags) do
        {:ok, tags}
      end
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{application: application}} ->
        {:ok, Repo.preload(application, [:tags, :resume], force: true)}

      {:error, :application, error, _changes} ->
        {:error, error}

      {:error, :tags, reason, _changes} ->
        {:error, put_tag_error(changeset, reason)}

      {:error, _step, error, _changes} ->
        {:error, error}
    end
  end

  @doc """
  Builds a changeset for editing an application owned by the scope.
  """
  def change_application(%Scope{} = scope, application_or_id, attrs \\ %{}) do
    scope
    |> fetch_application!(application_or_id)
    |> JobApplication.changeset(attrs)
    |> validate_resume_ownership(scope)
  end

  @doc """
  Updates an application and replaces its tag links atomically.

  Selected `tag_ids` must belong to the scope and inline `new_tag_names` are
  reused case-insensitively. Any invalid tag rolls back both the field updates
  and the tag links. Tag changes touch the application's `updated_at`.
  """
  def update_application_with_tags(
        %Scope{} = scope,
        application_or_id,
        attrs,
        tag_ids \\ [],
        new_tag_names \\ []
      ) do
    application = fetch_application!(scope, application_or_id)
    changeset = change_application(scope, application, attrs)

    Repo.transaction(fn ->
      with {:ok, application} <- Repo.update(changeset),
           {:ok, tags} <- resolve_tags(scope, tag_ids, new_tag_names),
           :ok <- sync_tag_links(application, tags) do
        Repo.preload(application, [:tags, :resume], force: true)
      else
        {:error, %Ecto.Changeset{} = error} ->
          Repo.rollback({:application_error, error})

        {:error, reason} ->
          Repo.rollback({:tag_error, put_tag_error(changeset, reason)})
      end
    end)
    |> normalize_transaction()
  end

  @doc """
  Replaces the tags linked to an application owned by the scope.

  Returns `{:ok, application}` with the tags preloaded, or an error changeset
  when any tag is unknown or belongs to another user.
  """
  def set_application_tags(%Scope{} = scope, application_or_id, tag_ids) do
    update_application_with_tags(scope, application_or_id, %{}, tag_ids, [])
  end

  @doc """
  Updates an application owned by the scope.

  Accepts a `%JobApplication{}` or an id; either way the record is re-fetched
  through the scope before updating.
  """
  def update_application(%Scope{} = scope, application_or_id, attrs) when is_map(attrs) do
    scope
    |> fetch_application!(application_or_id)
    |> JobApplication.changeset(attrs)
    |> validate_resume_ownership(scope)
    |> Repo.update()
  end

  @doc """
  Hard-deletes an application owned by the scope.

  Status history and tag links are removed by database cascades. Tags are not
  deleted.
  """
  def delete_application(%Scope{} = scope, application_or_id) do
    scope
    |> fetch_application!(application_or_id)
    |> Repo.delete()
  end

  @doc """
  Archives an application owned by the scope by setting `archived_at`.

  Archived applications are hidden from the default listing. The application's
  `updated_at` is touched.
  """
  def archive_application(%Scope{} = scope, application_or_id) do
    application = fetch_application!(scope, application_or_id)
    now = DateTime.utc_now(:second)

    application
    |> Ecto.Changeset.change(archived_at: now, updated_at: now)
    |> Repo.update()
  end

  @doc """
  Unarchives an application owned by the scope by clearing `archived_at`.

  The application's `updated_at` is touched.
  """
  def unarchive_application(%Scope{} = scope, application_or_id) do
    application = fetch_application!(scope, application_or_id)
    now = DateTime.utc_now(:second)

    application
    |> Ecto.Changeset.change(archived_at: nil, updated_at: now)
    |> Repo.update()
  end

  ## Status changes

  @doc """
  Builds a form changeset for changing an application's status.

  The same status as the application's current one and unknown status ids are
  rejected with validation errors. `notes` is trimmed, blank notes become
  `nil`, and notes are limited to 2,000 characters.
  """
  def change_status_changeset(%Scope{} = scope, application_or_id, attrs \\ %{}) do
    application = fetch_application!(scope, application_or_id)
    build_status_change_changeset(application, attrs)
  end

  @doc """
  Changes an application's status and appends a status history record atomically.

  Any status can transition to any other status. The current status and the
  target status must differ. The application's `updated_at` changes and the
  history row records the previous status, the new status, the change time, and
  optional trimmed notes.

  The application is re-fetched through the scope, so another user's
  application behaves as not found.
  """
  def change_status(%Scope{} = scope, application_or_id, attrs) when is_map(attrs) do
    application = fetch_application!(scope, application_or_id)
    changeset = build_status_change_changeset(application, attrs)

    if changeset.valid? do
      status = get_status(Ecto.Changeset.get_field(changeset, :status_id))
      commit_status_change(application, status, changeset)
    else
      {:error, changeset}
    end
  end

  ## Status history (append-only reads)

  @doc """
  Lists the status history for an application owned by the scope, oldest first.
  """
  def list_status_history(%Scope{} = scope, application_or_id) do
    application = fetch_application!(scope, application_or_id)

    from(history in ApplicationStatusHistory,
      where: history.application_id == ^application.id,
      order_by: [asc: history.changed_at, asc: history.id],
      preload: [:previous_status, :new_status]
    )
    |> Repo.all()
  end

  ## Tags

  @doc """
  Lists the tags currently linked to an application owned by the scope.
  """
  def list_application_tags(%Scope{} = scope, application_or_id) do
    application = fetch_application!(scope, application_or_id)

    from(tag in Tag,
      join: application_tag in ApplicationTag,
      on:
        application_tag.tag_id == tag.id and
          application_tag.application_id == ^application.id,
      where: tag.user_id == ^scope.user.id,
      order_by: [asc: tag.name, asc: tag.id]
    )
    |> Repo.all()
  end

  @doc """
  Links a tag to an application owned by the scope and touches the
  application's `updated_at`.

  The tag id is looked up through `TrackMyJobEx.Tags` so a tag owned by another
  user is treated as not found. Both writes happen in one transaction.
  """
  def add_tag_to_application(%Scope{} = scope, application_or_id, tag_or_id) do
    Repo.transaction(fn ->
      application = fetch_application!(scope, application_or_id)
      tag = Tags.get_tag!(scope, association_id(tag_or_id))

      %ApplicationTag{}
      |> ApplicationTag.changeset(%{application_id: application.id, tag_id: tag.id})
      |> Repo.insert()
      |> case do
        {:ok, application_tag} ->
          touch_application(application)
          application_tag

        {:error, changeset} ->
          Repo.rollback(changeset)
      end
    end)
  end

  @doc """
  Unlinks a tag from an application owned by the scope and touches the
  application's `updated_at`.

  Returns `{:ok, :ok}` on success or `{:error, :not_found}` when the link does
  not exist. An application or tag owned by another user is treated as not
  found.
  """
  def remove_tag_from_application(%Scope{} = scope, application_or_id, tag_or_id) do
    Repo.transaction(fn ->
      application = fetch_application!(scope, application_or_id)
      tag = Tags.get_tag!(scope, association_id(tag_or_id))

      from(application_tag in ApplicationTag,
        where:
          application_tag.application_id == ^application.id and
            application_tag.tag_id == ^tag.id
      )
      |> Repo.delete_all()
      |> case do
        {1, _rows} ->
          touch_application(application)
          :ok

        {0, _rows} ->
          Repo.rollback(:not_found)
      end
    end)
  end

  ## Helpers

  defp validate_resume_ownership(changeset, %Scope{} = scope) do
    case Ecto.Changeset.get_field(changeset, :resume_id) do
      nil ->
        changeset

      resume_id ->
        if Repo.exists?(
             from(resume in Resume,
               where: resume.id == ^resume_id and resume.user_id == ^scope.user.id
             )
           ) do
          changeset
        else
          Ecto.Changeset.add_error(
            changeset,
            :resume_id,
            "is invalid or not owned by current user"
          )
        end
    end
  end

  defp insert_application_with_initial_history(changeset) do
    Ecto.Multi.new()
    |> put_application_and_initial_history(changeset)
    |> Repo.transaction()
    |> case do
      {:ok, %{application: application}} -> {:ok, application}
      {:error, _step, error, _changes} -> {:error, error}
    end
  end

  defp put_application_and_initial_history(multi, changeset) do
    multi
    |> Ecto.Multi.insert(:application, changeset)
    |> Ecto.Multi.insert(:initial_history, fn %{application: application} ->
      initial_history_changeset(application)
    end)
  end

  defp initial_history_changeset(application) do
    build_history_changeset(
      application,
      nil,
      application.status_id,
      nil,
      application.inserted_at
    )
  end

  defp build_history_changeset(application, previous_status_id, new_status_id, notes, changed_at) do
    %ApplicationStatusHistory{application_id: application.id}
    |> ApplicationStatusHistory.changeset(%{
      previous_status_id: previous_status_id,
      new_status_id: new_status_id,
      changed_at: changed_at,
      notes: notes
    })
  end

  defp build_status_change_changeset(application, attrs) do
    %StatusChange{}
    |> StatusChange.changeset(attrs)
    |> validate_new_status(application)
  end

  defp validate_new_status(changeset, application) do
    case Ecto.Changeset.get_field(changeset, :status_id) do
      nil ->
        changeset

      status_id ->
        cond do
          status_id == application.status_id ->
            Ecto.Changeset.add_error(
              changeset,
              :status_id,
              "is already the current status"
            )

          is_nil(get_status(status_id)) ->
            Ecto.Changeset.add_error(changeset, :status_id, "is not a valid status")

          true ->
            changeset
        end
    end
  end

  defp commit_status_change(application, status, changeset) do
    now = DateTime.utc_now(:second)
    notes = Ecto.Changeset.get_field(changeset, :notes)

    Ecto.Multi.new()
    |> Ecto.Multi.update(
      :application,
      Ecto.Changeset.change(application, status_id: status.id)
    )
    |> Ecto.Multi.insert(:history, fn _changes ->
      build_history_changeset(application, application.status_id, status.id, notes, now)
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{application: updated}} ->
        {:ok, Repo.preload(updated, :status, force: true)}

      {:error, _step, error, _changes} ->
        {:error, error}
    end
  end

  defp fetch_application!(%Scope{} = scope, %JobApplication{id: id}) do
    get_application!(scope, id)
  end

  defp fetch_application!(%Scope{} = scope, id) do
    get_application!(scope, id)
  end

  defp association_id(%{id: id}), do: id
  defp association_id(id), do: id

  defp touch_application(application) do
    now = DateTime.utc_now(:second)

    from(a in JobApplication, where: a.id == ^application.id)
    |> Repo.update_all(set: [updated_at: now])

    :ok
  end

  defp resolve_tags(scope, tag_ids, new_tag_names) do
    with {:ok, selected} <- fetch_tags_by_ids(scope, tag_ids),
         {:ok, created} <- get_or_create_tags(scope, new_tag_names) do
      {:ok, Enum.uniq_by(selected ++ created, & &1.id)}
    end
  end

  defp fetch_tags_by_ids(scope, ids) do
    with {:ok, ids} <- cast_ids(List.wrap(ids)) do
      tags =
        from(tag in Tag,
          where: tag.user_id == ^scope.user.id and tag.id in ^ids
        )
        |> Repo.all()

      if length(tags) == length(ids), do: {:ok, tags}, else: {:error, :invalid_tag}
    end
  end

  defp cast_ids(ids) do
    ids
    |> Enum.reduce_while({:ok, []}, fn id, {:ok, acc} ->
      case cast_id(id) do
        {:ok, id} -> {:cont, {:ok, [id | acc]}}
        :error -> {:halt, :error}
      end
    end)
    |> case do
      {:ok, ids} -> {:ok, ids |> Enum.reverse() |> Enum.uniq()}
      :error -> {:error, :invalid_tag}
    end
  end

  defp get_or_create_tags(scope, names) when is_list(names) do
    names =
      names
      |> Enum.filter(&is_binary/1)
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.uniq_by(&String.downcase/1)

    Enum.reduce_while(names, {:ok, []}, fn name, {:ok, acc} ->
      case Tags.get_or_create_tag(scope, name) do
        {:ok, tag} -> {:cont, {:ok, [tag | acc]}}
        {:error, _reason} -> {:halt, {:error, :invalid_tag}}
      end
    end)
    |> case do
      {:ok, tags} -> {:ok, Enum.reverse(tags)}
      error -> error
    end
  end

  defp get_or_create_tags(_scope, _names), do: {:error, :invalid_tag}

  defp sync_tag_links(application, tags) do
    current_ids = linked_tag_ids(application)
    desired_ids = tags |> Enum.map(& &1.id) |> Enum.uniq()
    to_add = desired_ids -- current_ids
    to_remove = current_ids -- desired_ids

    if to_add != [] or to_remove != [] do
      delete_tag_links(application, to_remove)
      insert_tag_links(application, to_add)
      touch_application(application)
    end

    :ok
  end

  defp linked_tag_ids(application) do
    from(application_tag in ApplicationTag,
      where: application_tag.application_id == ^application.id,
      select: application_tag.tag_id
    )
    |> Repo.all()
  end

  defp delete_tag_links(_application, []), do: :ok

  defp delete_tag_links(application, tag_ids) do
    from(application_tag in ApplicationTag,
      where:
        application_tag.application_id == ^application.id and
          application_tag.tag_id in ^tag_ids
    )
    |> Repo.delete_all()

    :ok
  end

  defp insert_tag_links(_application, []), do: :ok

  defp insert_tag_links(application, tag_ids) do
    rows = Enum.map(tag_ids, &%{application_id: application.id, tag_id: &1})
    Repo.insert_all(ApplicationTag, rows)
    :ok
  end

  defp link_tags(application, tags) do
    rows = Enum.map(tags, &%{application_id: application.id, tag_id: &1.id})
    Repo.insert_all(ApplicationTag, rows)
    :ok
  end

  defp put_tag_error(changeset, _reason) do
    Ecto.Changeset.add_error(changeset, :tags, "contain an invalid or unknown tag")
  end

  defp normalize_transaction({:ok, application}), do: {:ok, application}
  defp normalize_transaction({:error, {:application_error, changeset}}), do: {:error, changeset}
  defp normalize_transaction({:error, {:tag_error, changeset}}), do: {:error, changeset}

  defp list_suggestions(%Scope{} = scope, field) do
    from(application in JobApplication,
      where:
        application.user_id == ^scope.user.id and
          not is_nil(field(application, ^field)),
      order_by: [asc: application.inserted_at, asc: application.id],
      select: field(application, ^field)
    )
    |> Repo.all()
    |> Enum.uniq_by(&String.downcase/1)
    |> Enum.sort_by(&{String.downcase(&1), &1})
  end

  ## Listing helpers

  defp normalize_param_keys(params) do
    Map.new(params, fn {key, value} -> {to_string(key), value} end)
  end

  defp filtered_query(%Scope{} = scope, filters) do
    from(application in JobApplication, where: application.user_id == ^scope.user.id)
    |> filter_by_search(filters.q)
    |> filter_by_text(:company_name, filters.company)
    |> filter_by_text(:recruiter_name, filters.recruiter)
    |> filter_by_status(filters.status)
    |> filter_by_fit(filters.fit)
    |> filter_by_position_type(filters.position_type)
    |> filter_by_tags(filters.tags)
    |> filter_by_archived(filters.archived)
  end

  defp filter_by_search(query, nil), do: query

  defp filter_by_search(query, term) do
    pattern = "%" <> escape_like(String.downcase(term)) <> "%"

    where(
      query,
      [application],
      fragment("lower(?) LIKE ? ESCAPE '\\'", application.position, ^pattern) or
        fragment("lower(?) LIKE ? ESCAPE '\\'", application.company_name, ^pattern)
    )
  end

  defp filter_by_text(query, _field, nil), do: query

  defp filter_by_text(query, field, value) do
    where(
      query,
      [application],
      fragment("lower(?) = lower(?)", field(application, ^field), ^value)
    )
  end

  defp filter_by_status(query, nil), do: query

  defp filter_by_status(query, slug) do
    status_ids =
      from status in Status,
        where: status.slug == ^slug,
        select: status.id

    where(query, [application], application.status_id in subquery(status_ids))
  end

  defp filter_by_fit(query, nil), do: query
  defp filter_by_fit(query, fit), do: where(query, [application], application.fit == ^fit)

  defp filter_by_position_type(query, nil), do: query

  defp filter_by_position_type(query, position_type),
    do: where(query, [application], application.position_type == ^position_type)

  defp filter_by_archived(query, :active) do
    where(query, [application], is_nil(application.archived_at))
  end

  defp filter_by_archived(query, :archived) do
    where(query, [application], not is_nil(application.archived_at))
  end

  defp filter_by_archived(query, :all), do: query

  defp filter_by_tags(query, []), do: query

  defp filter_by_tags(query, tag_ids) do
    matching_ids =
      from application_tag in ApplicationTag,
        where: application_tag.tag_id in ^tag_ids,
        group_by: application_tag.application_id,
        having: count(application_tag.tag_id) == ^length(tag_ids),
        select: application_tag.application_id

    where(query, [application], application.id in subquery(matching_ids))
  end

  defp order_by_sort(query, "created", "asc") do
    order_by(query, [application], asc: application.inserted_at, asc: application.id)
  end

  defp order_by_sort(query, "created", _direction) do
    order_by(query, [application], desc: application.inserted_at, desc: application.id)
  end

  defp order_by_sort(query, "start_date", "asc") do
    order_by(query, [application],
      asc: fragment("CASE WHEN ? IS NULL THEN 1 ELSE 0 END", application.start_date),
      asc: application.start_date,
      asc: application.id
    )
  end

  defp order_by_sort(query, "start_date", _direction) do
    order_by(query, [application],
      asc: fragment("CASE WHEN ? IS NULL THEN 1 ELSE 0 END", application.start_date),
      desc: application.start_date,
      desc: application.id
    )
  end

  defp order_by_sort(query, "updated", "asc") do
    order_by(query, [application], asc: application.updated_at, asc: application.id)
  end

  defp order_by_sort(query, "updated", _direction) do
    order_by(query, [application], desc: application.updated_at, desc: application.id)
  end

  defp filters_active?(filters) do
    filters.tags != [] or
      Enum.any?(
        [
          filters.q,
          filters.status,
          filters.company,
          filters.recruiter,
          filters.fit,
          filters.position_type
        ],
        &is_binary/1
      ) or
      filters.archived != :active
  end

  defp normalize_text(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      text -> text
    end
  end

  defp normalize_text(_value), do: nil

  defp normalize_status(value) when is_binary(value) do
    slug = value |> String.trim() |> String.downcase()

    if slug in Enum.map(list_statuses(), & &1.slug), do: slug
  end

  defp normalize_status(_value), do: nil

  defp normalize_fit(value) when value in ["good", "moderate", "poor"], do: value
  defp normalize_fit(_value), do: nil

  defp normalize_position_type(value)
       when value in ["direct", "agency", "contract", "freelance"],
       do: value

  defp normalize_position_type(_value), do: nil

  defp normalize_archived(value) when value in [true, "true", "1", "archived"] do
    :archived
  end

  defp normalize_archived(value) when value in ["all"] do
    :all
  end

  defp normalize_archived(_value), do: :active

  defp normalize_tag_ids(%Scope{} = scope, value) do
    ids =
      value
      |> List.wrap()
      |> Enum.flat_map(fn
        value when is_binary(value) -> String.split(value, ",")
        value -> [value]
      end)
      |> Enum.flat_map(fn value ->
        case cast_id(value) do
          {:ok, id} -> [id]
          :error -> []
        end
      end)
      |> Enum.uniq()

    case ids do
      [] ->
        []

      ids ->
        from(tag in Tag,
          where: tag.user_id == ^scope.user.id and tag.id in ^ids,
          select: tag.id
        )
        |> Repo.all()
        |> Enum.sort()
    end
  end

  defp normalize_sort(value) when is_binary(value) do
    value = value |> String.trim() |> String.downcase()
    if value in @sort_fields, do: value, else: "start_date"
  end

  defp normalize_sort(_value), do: "start_date"

  defp normalize_direction(value) when is_binary(value) do
    value = value |> String.trim() |> String.downcase()
    if value in @sort_directions, do: value, else: "desc"
  end

  defp normalize_direction(_value), do: "desc"

  defp normalize_page(value) when is_integer(value), do: max(value, 1)

  defp normalize_page(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {page, ""} -> max(page, 1)
      _ -> 1
    end
  end

  defp normalize_page(_value), do: 1

  defp escape_like(value) do
    value
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end

  defp cast_id(id), do: Ecto.Type.cast(:id, id)
end
