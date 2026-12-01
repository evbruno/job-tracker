defmodule TrackMyJobEx.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :authenticated_at, :utc_datetime, virtual: true
    field :is_admin, :boolean, default: false
    field :temporary_password, :boolean, default: false
    field :time_zone, :string

    timestamps(type: :utc_datetime)
  end

  def password_changeset(user, attrs) do
    user
    |> cast(attrs, [:password])
    |> validate_required([:password])
    |> validate_length(:password, min: 12, max: 72)
    |> validate_length(:password, max: 72, count: :bytes)
    |> maybe_hash_password(hash_password: true)
    |> put_change(:temporary_password, false)
  end

  def time_zone_changeset(user, attrs) do
    user
    |> cast(attrs, [:time_zone])
    |> validate_required([:time_zone])
    |> validate_length(:time_zone, max: 64)
    |> validate_change(:time_zone, fn :time_zone, time_zone ->
      case DateTime.now(time_zone) do
        {:ok, _datetime} -> []
        {:error, _reason} -> [time_zone: "is not a valid time zone"]
      end
    end)
  end

  @doc """
  A changeset for provisioning a user with an email and a password.

  ## Options

    * `:validate_unique` - Set to false to skip the email uniqueness query,
      useful when displaying live validations. Defaults to `true`.
    * `:hash_password` - Hashes the password and removes the virtual field.
      Defaults to `true`.
  """
  def creation_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email, :password])
    |> validate_required([:email, :password])
    |> validate_email(opts)
    |> validate_password(opts)
  end

  defp validate_email(changeset, opts) do
    changeset =
      changeset
      |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/,
        message: "must have the @ sign and no spaces"
      )
      |> validate_length(:email, max: 160)

    if Keyword.get(opts, :validate_unique, true) do
      changeset
      |> unsafe_validate_unique(:email, TrackMyJobEx.Repo)
      |> unique_constraint(:email)
    else
      changeset
    end
  end

  defp validate_password(changeset, opts) do
    changeset
    |> validate_length(:password, min: 12, max: 72)
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      |> validate_length(:password, max: 72, count: :bytes)
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  @doc """
  Verifies the password.

  If there is no user or the user doesn't have a password, we call
  `Bcrypt.no_user_verify/0` to avoid timing attacks.
  """
  def valid_password?(%TrackMyJobEx.Accounts.User{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end
end
