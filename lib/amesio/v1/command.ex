# Copyright (c) Amesio <support@amesio.com>

defmodule Amesio.V1.Command do
  @moduledoc """
  Base command behaviour and execution logic for API requests.
  """

  defmodule Result do
    @moduledoc """
    Result of an API command execution.
    """

    @type t :: %__MODULE__{
      success: boolean(),
      status_code: String.t(),
      headers: map(),
      body: any()
    }

    defstruct [:success, :status_code, :headers, :body]
  end

  @callback path() :: String.t()
  @callback method() :: String.t()
  @callback headers(struct()) :: map()
  @callback params(struct()) :: map() | nil
  @callback query(struct()) :: map() | nil
  @callback body(struct()) :: any() | nil

  @doc """
  Execute a command against the API client.

  ## Parameters

    * `command` - The command struct implementing the Command behaviour.
    * `client` - The client to use for sending the request.

  ## Returns

  A `Result` struct with success flag, status code, headers, and body.
  """
  @spec execute(struct(), Amesio.V1.Client.t()) :: Result.t()
  def execute(command, client) do
    mod = command.__struct__
    compiled_path = compile_path(mod.path(), mod.params(command))
    url = client.endpoint <> compiled_path

    request_headers = Map.merge(client.default_headers, mod.headers(command))
    request_query = mod.query(command)
    request_body = mod.body(command)

    # Req's own retry stays off: the client's send loop is the one retry
    # policy (max_retries, backoff, one Idempotency-Key per call). With both,
    # every attempt it made was itself retried up to three times.
    response =
      Req.new(url: url, headers: request_headers, receive_timeout: client.timeout, retry: false)
      |> maybe_put_query(request_query)
      |> maybe_put_body(request_body)
      |> Req.request(method: String.to_atom(mod.method()))

    case response do
      {:ok, %Req.Response{status: status, headers: resp_headers, body: resp_body}} ->
        %Result{
          success: status >= 200 and status < 300,
          status_code: Integer.to_string(status),
          headers: Map.new(resp_headers),
          body: resp_body
        }

      {:error, exception} ->
        raise exception
    end
  end

  defp compile_path(path, nil), do: path

  defp compile_path(path, params) do
    # Each value is one path segment: "/", "?" and "#" must not reshape the URL.
    Regex.replace(~r/\{([a-zA-Z0-9]+)\}/, path, fn _match, key ->
      case Map.fetch(params, key) do
        {:ok, value} -> URI.encode(to_string(value), &URI.char_unreserved?/1)
        :error -> "{#{key}}"
      end
    end)
  end

  defp maybe_put_query(req, nil), do: req
  defp maybe_put_query(req, query), do: Req.merge(req, params: query)

  defp maybe_put_body(req, nil), do: req
  defp maybe_put_body(req, body), do: Req.merge(req, json: body)
end
