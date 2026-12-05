defmodule TrackMyJobEx.Accounts.UserConfig do
  @moduledoc """
  User-owned profile defaults and custom CV print CSS.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @max_css_bytes 10_000
  @profile_fields ~w(full_name headline phone location linkedin_url github_url portfolio_url)a

  schema "user_configs" do
    field :email, :string
    field :full_name, :string
    field :headline, :string
    field :phone, :string
    field :location, :string
    field :linkedin_url, :string
    field :github_url, :string
    field :portfolio_url, :string
    field :custom_css, :string

    belongs_to :user, TrackMyJobEx.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def profile_fields, do: @profile_fields
  def shared_fields, do: [:email | @profile_fields]
  def max_css_bytes, do: @max_css_bytes

  def changeset(user_config, attrs) do
    user_config
    |> cast(attrs, @profile_fields ++ [:email, :custom_css])
    |> trim_text_fields()
    |> validate_length(:email, max: 255)
    |> validate_length(:full_name, max: 255)
    |> validate_length(:headline, max: 255)
    |> validate_length(:phone, max: 50)
    |> validate_length(:location, max: 255)
    |> validate_email()
    |> validate_profile_urls()
    |> validate_custom_css()
    |> unique_constraint(:user_id)
  end

  def safe_print_css(nil), do: nil

  def safe_print_css(%__MODULE__{custom_css: css}) do
    if valid_custom_css?(css), do: css, else: nil
  end

  def valid_custom_css?(nil), do: true

  def valid_custom_css?(css) when is_binary(css) do
    downcased = String.downcase(css)

    byte_size(css) <= @max_css_bytes and
      not Regex.match?(~r/@import\b|url\s*\(|image-set\s*\(|@font-face\b/i, downcased) and
      not Regex.match?(~r/<|https?:|\/\//i, downcased)
  end

  def valid_custom_css?(_), do: false

  defp trim_text_fields(changeset) do
    Enum.reduce(@profile_fields ++ [:email, :custom_css], changeset, &trim_field/2)
  end

  defp validate_email(changeset) do
    changeset
    |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/,
      message: "must have the @ sign and no spaces"
    )
  end

  defp validate_profile_urls(changeset) do
    Enum.reduce([:linkedin_url, :github_url, :portfolio_url], changeset, &validate_profile_url/2)
  end

  defp trim_field(field, changeset) do
    case get_change(changeset, field) do
      value when is_binary(value) ->
        put_change(changeset, field, blank_to_nil(String.trim(value)))

      _ ->
        changeset
    end
  end

  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value

  defp validate_profile_url(field, changeset) do
    case get_field(changeset, field) do
      nil ->
        changeset

      url ->
        if valid_http_url?(url),
          do: changeset,
          else: add_error(changeset, field, "must be an absolute http or https URL with a host")
    end
  end

  defp valid_http_url?(url) do
    case URI.new(url) do
      {:ok, %URI{scheme: scheme, host: host}}
      when scheme in ["http", "https"] and is_binary(host) and host != "" ->
        true

      _ ->
        false
    end
  end

  defp validate_custom_css(changeset) do
    case get_field(changeset, :custom_css) do
      nil ->
        changeset

      css ->
        if valid_custom_css?(css) do
          changeset
        else
          add_error(
            changeset,
            :custom_css,
            "must be at most #{@max_css_bytes} bytes and cannot load external resources"
          )
        end
    end
  end
end
