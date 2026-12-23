# Copyright (c) Amesio <support@amesio.com>

defmodule Amesio.V1.Commands.ClientV1StaffUpsertTimeOff do
  @moduledoc """
  Write a staff member's time off under the app's own reference.

  See: https://amesio.com/business/docs/api/operation/client.v1.staff.upsertStaffTimeOff
  """

  @behaviour Amesio.V1.Command

  defstruct [:params, :query, :body, :headers]

  @type t :: %__MODULE__{
    headers: map(),
    params: map(),
    query: map() | nil,
    body: any() | nil,
  }

  @doc """
  Create a new ClientV1StaffUpsertTimeOff command.

  ## Parameters

    * `:headers` - Request headers including authorization.
    * `:params` - Path parameters.
    * `:query` - Query string parameters.
    * `:body` - Request body.
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      headers: Keyword.get(opts, :headers, %{}),
      params: Keyword.fetch!(opts, :params),
      query: Keyword.get(opts, :query),
      body: Keyword.get(opts, :body),
    }
  end

  @impl true
  def path, do: "/v1/workspaces/{workspaceId}/staff/{memberId}/time-off/{externalRef}"

  @impl true
  def method, do: "put"

  @impl true
  def headers(%__MODULE__{headers: headers}), do: headers

  @impl true
  def params(%__MODULE__{params: params}), do: params

  @impl true
  def query(%__MODULE__{query: query}), do: query

  @impl true
  def body(%__MODULE__{body: body}), do: body
end
