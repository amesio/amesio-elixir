# Copyright (c) Amesio <support@amesio.com>

defmodule Amesio.V1.Commands.ClientV1WorkspacesReadServiceType do
  @moduledoc """
  Read one service.

  See: https://amesio.com/business/docs/api/operation/client.v1.workspaces.readServiceType
  """

  @behaviour Amesio.V1.Command

  defstruct [:params, :query, :headers]

  @type t :: %__MODULE__{
    headers: map(),
    params: map(),
    query: map() | nil,
  }

  @doc """
  Create a new ClientV1WorkspacesReadServiceType command.

  ## Parameters

    * `:headers` - Request headers including authorization.
    * `:params` - Path parameters.
    * `:query` - Query string parameters.
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      headers: Keyword.get(opts, :headers, %{}),
      params: Keyword.fetch!(opts, :params),
      query: Keyword.get(opts, :query),
    }
  end

  @impl true
  def path, do: "/v1/workspaces/{workspaceId}/service-types/{serviceTypeId}"

  @impl true
  def method, do: "get"

  @impl true
  def headers(%__MODULE__{headers: headers}), do: headers

  @impl true
  def params(%__MODULE__{params: params}), do: params

  @impl true
  def query(%__MODULE__{query: query}), do: query

  @impl true
  def body(%__MODULE__{}), do: nil
end
