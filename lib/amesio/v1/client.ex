# Copyright (c) Amesio <support@amesio.com>

defmodule Amesio.V1.Client do
  @moduledoc """
  HTTP client for communicating with the Amesio API.
  """

  @version "1.0.8"
  @max_products 8
  @max_product_length 64
  @telemetry_disabled_env "AMESIO_TELEMETRY_DISABLED"
  @credential_headers ["x-api-key", "authorization"]

  alias Amesio.V1.Error.{
    AmesioError,
    ValidationError,
    UnauthorizedError,
    ForbiddenError,
    NotFoundError,
    ConflictError,
    RateLimitError,
    ServerError
  }

  defstruct [:endpoint, :api_key, :access_token, :default_headers, :timeout, :max_retries, :retry_base_delay]

  @type t :: %__MODULE__{
    endpoint: String.t(),
    api_key: String.t() | nil,
    access_token: String.t() | nil,
    default_headers: map(),
    timeout: number(),
    max_retries: non_neg_integer(),
    retry_base_delay: number()
  }

  @doc """
  Create a new Client with the given configuration options.

  ## Options

    * `:endpoint` - Base URL for the API. Defaults to `"https://api.amesio.com"`.
    * `:api_key` - Workspace API key, sent in the `x-api-key` header.
    * `:access_token` - OAuth access token of an installed app, sent as `authorization: Bearer <token>`.
    * `:headers` - Default headers to include in every request.
    * `:timeout` - Request timeout in milliseconds. Defaults to `30_000`.
    * `:max_retries` - Maximum number of retries for retryable errors. Defaults to `3`.
    * `:retry_base_delay` - Base delay in milliseconds for exponential backoff. Defaults to `500`.
    * `:user_agent_products` - Products that name what is built on this SDK, each `"name/version"`,
      sent in this order before `amesio-elixir/<version>` in `x-user-agent`. A malformed entry or
      one over 64 characters is dropped, and only the first eight are kept. Defaults to `[]`.
    * `:telemetry_disabled` - When `true`, sends no `x-user-agent` and ignores
      `:user_agent_products`. Setting the environment variable `AMESIO_TELEMETRY_DISABLED` to `1`
      or `true` does the same. Headers passed in `:headers` are still sent. Defaults to `false`.

  Raises `ArgumentError` when both `:api_key` and `:access_token` are given.
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    endpoint = Keyword.get(opts, :endpoint, "https://api.amesio.com")
    api_key = Keyword.get(opts, :api_key, nil)
    access_token = Keyword.get(opts, :access_token, nil)

    if api_key not in [nil, ""] and access_token not in [nil, ""] do
      raise ArgumentError, "pass either :api_key or :access_token to the Amesio client, not both"
    end

    headers = Keyword.get(opts, :headers, %{})
    timeout = Keyword.get(opts, :timeout, 30_000)
    max_retries = Keyword.get(opts, :max_retries, 3)
    retry_base_delay = Keyword.get(opts, :retry_base_delay, 500)

    telemetry_disabled? = Keyword.get(opts, :telemetry_disabled, false) == true or telemetry_disabled_by_env?()

    # The SDK names itself only in x-user-agent and never sets user-agent,
    # which stays Req's own. Header names are case-insensitive, so a caller's
    # x-user-agent in any case replaces the SDK's rather than being sent beside it.
    caller_names = headers |> Map.keys() |> Enum.map(&(&1 |> to_string() |> String.downcase()))

    identification =
      if telemetry_disabled? do
        %{}
      else
        user_agent = user_agent(Keyword.get(opts, :user_agent_products, []))

        %{"x-user-agent" => user_agent}
      end

    sdk_headers = Map.drop(identification, caller_names)

    default_headers =
      sdk_headers
      |> Map.merge(headers)
      |> Map.merge(%{"content-type" => "application/json"})

    default_headers =
      if api_key in [nil, ""] do
        default_headers
      else
        Map.put(default_headers, "x-api-key", api_key)
      end

    default_headers =
      if access_token in [nil, ""] do
        default_headers
      else
        Map.put(default_headers, "authorization", "Bearer #{access_token}")
      end

    %__MODULE__{
      endpoint: endpoint,
      api_key: api_key,
      access_token: access_token,
      default_headers: default_headers,
      timeout: timeout,
      max_retries: max_retries,
      retry_base_delay: retry_base_delay
    }
  end

  @doc """
  Send a command to the API with automatic retries.

  ## Parameters

    * `client` - The client instance.
    * `command` - The command struct to execute against the API.
    * `opts` - Options:
      * `:raise_on_error` - Raise on a non-2xx answer. Defaults to `true`.
      * `:api_key` - A workspace API key for this request only, sent in `x-api-key` in place of
        every credential the client carries. Every retry of the request carries it; the client
        is unchanged.
      * `:access_token` - An OAuth access token for this request only, sent as
        `authorization: Bearer <token>` in place of every credential the client carries. Pass
        `:api_key` or `:access_token`, not both. Headers set on the command itself still win.

  ## Returns

  A `Amesio.V1.Command.Result` struct.

  ## Raises

  `ArgumentError` when both `:api_key` and `:access_token` are given; no request is sent.
  An error from `Amesio.V1.Error` on non-2xx responses (when raise_on_error is true).
  """
  @spec send(t(), struct(), keyword()) :: Amesio.V1.Command.Result.t()
  def send(%__MODULE__{} = client, command, opts \\ []) do
    raise_on_error = Keyword.get(opts, :raise_on_error, true)
    credential = request_credential(Keyword.get(opts, :api_key), Keyword.get(opts, :access_token))

    client
    |> with_request_credential(command, credential)
    |> with_idempotency_key(command)
    |> do_send(command, 0, nil, raise_on_error)
  end

  @doc """
  The caller's products, then the SDK, e.g.
  `my-crm-sync/2.1.0 amesio-elixir/1.2.3`. `products` takes the
  `:user_agent_products` option of `new/1`.
  """
  @spec user_agent(list()) :: String.t()
  def user_agent(products \\ []) do
    Enum.join(valid_products(products) ++ ["amesio-elixir/#{@version}"], " ")
  end

  # Whether AMESIO_TELEMETRY_DISABLED is 1 or true, in any case, spaces ignored.
  defp telemetry_disabled_by_env? do
    value = (System.get_env(@telemetry_disabled_env) || "") |> String.trim() |> String.downcase()

    value in ["1", "true"]
  end

  # The well-formed entries of `:user_agent_products`, in order, at most eight.
  # A malformed or overlong entry is dropped rather than raised: a library that
  # passes an undefined version must never break its users' requests.
  defp valid_products(products) when is_list(products) do
    products
    |> Enum.filter(&product?/1)
    |> Enum.take(@max_products)
  end

  defp valid_products(_products), do: []

  # One product a caller names in front of the SDK: name/version, each half an
  # RFC 9110 token. The regex stays inline: a compiled one cannot be stored in a
  # module attribute on OTP 28.
  defp product?(product) when is_binary(product) and byte_size(product) <= @max_product_length do
    Regex.match?(~r/\A[!#$%&'*+.^_`|~0-9A-Za-z-]+\/[!#$%&'*+.^_`|~0-9A-Za-z-]+\z/, product)
  end

  defp product?(_product), do: false

  # The header for a credential given to send/3, or nil when neither is given.
  # An empty string counts as not given, as in new/1.
  defp request_credential(api_key, access_token) do
    has_api_key? = api_key not in [nil, ""]
    has_access_token? = access_token not in [nil, ""]

    cond do
      has_api_key? and has_access_token? ->
        raise ArgumentError, "pass either :api_key or :access_token to send/3, not both"

      has_api_key? ->
        {"x-api-key", api_key}

      has_access_token? ->
        {"authorization", "Bearer #{access_token}"}

      true ->
        nil
    end
  end

  # This call's copy of the client, whose default headers carry the credential
  # given to send/3 in place of every credential the client carries, from
  # `:api_key`, `:access_token` or `:headers`, in any case. A header the
  # command sets itself wins, so the credential is left out when the command
  # carries the same header. The caller's client is untouched.
  defp with_request_credential(%__MODULE__{} = client, _command, nil), do: client

  defp with_request_credential(%__MODULE__{} = client, command, {name, value}) do
    headers =
      client.default_headers
      |> Enum.reject(fn {header, _} -> String.downcase(to_string(header)) in @credential_headers end)
      |> Map.new()

    headers =
      if name in command_header_names(command) do
        headers
      else
        Map.put(headers, name, value)
      end

    %{client | default_headers: headers}
  end

  # The names of the headers the command sets itself, in lower case.
  defp command_header_names(command) do
    mod = command.__struct__

    command
    |> mod.headers()
    |> Map.keys()
    |> Enum.map(&(&1 |> to_string() |> String.downcase()))
  end

  # One `Idempotency-Key` per logical call, reused by every retry of it: a
  # retried POST or PATCH whose first attempt reached the server would otherwise
  # apply twice. It rides on this call's copy of the default headers, so the
  # caller's command is untouched and a key it already carries still wins.
  defp with_idempotency_key(%__MODULE__{} = client, command) do
    mod = command.__struct__
    method = mod.method() |> to_string() |> String.upcase()
    has_key? = "idempotency-key" in command_header_names(command)

    if method in ["POST", "PATCH"] and not has_key? do
      %{client | default_headers: Map.put(client.default_headers, "idempotency-key", new_idempotency_key())}
    else
      client
    end
  end

  # A random UUID v4.
  defp new_idempotency_key do
    <<a::48, _::4, b::12, _::2, c::62>> = :crypto.strong_rand_bytes(16)
    <<uuid::128>> = <<a::48, 4::4, b::12, 2::2, c::62>>

    hex =
      uuid
      |> Integer.to_string(16)
      |> String.pad_leading(32, "0")
      |> String.downcase()

    Enum.join([
      String.slice(hex, 0, 8),
      String.slice(hex, 8, 4),
      String.slice(hex, 12, 4),
      String.slice(hex, 16, 4),
      String.slice(hex, 20, 12)
    ], "-")
  end

  defp do_send(%__MODULE__{} = client, command, attempt, _last_result, raise_on_error) do
    result = Amesio.V1.Command.execute(command, client)

    cond do
      result.success ->
        result

      !retryable?(result.status_code) || attempt >= client.max_retries ->
        if raise_on_error, do: raise_for_status(result)
        result

      true ->
        delay = client.retry_base_delay * :math.pow(2, attempt) |> trunc()
        Process.sleep(delay)
        do_send(client, command, attempt + 1, result, raise_on_error)
    end
  end

  defp retryable?(status_code) do
    status = if is_binary(status_code), do: String.to_integer(status_code), else: status_code
    status == 429 || status >= 500
  end

  defp raise_for_status(result) do
    status = if is_binary(result.status_code), do: String.to_integer(result.status_code), else: result.status_code
    message = if is_map(result.body), do: Map.get(result.body, "message", ""), else: ""

    error_mod = case status do
      400 -> ValidationError
      401 -> UnauthorizedError
      403 -> ForbiddenError
      404 -> NotFoundError
      409 -> ConflictError
      429 -> RateLimitError
      s when s >= 500 -> ServerError
      _ -> AmesioError
    end

    raise error_mod, message: message, status_code: status, body: result.body
  end
end
