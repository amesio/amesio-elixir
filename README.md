# Amesio

[![Hex](https://img.shields.io/hexpm/v/amesio)](https://hex.pm/packages/amesio)

Official Amesio Elixir SDK.

📖 **[Documentation](https://amesio.com/business/docs/sdks/elixir)** · 📦 **[Hex](https://hex.pm/packages/amesio)** · 🐙 **[Source](https://github.com/amesio/amesio-elixir)**

## Install

On **Hex**: [`amesio`](https://hex.pm/packages/amesio)

```elixir
defp deps do
  [
    {:amesio, "1.0.8"}
  ]
end
```

## Supported runtimes

Elixir 1.17 or later (`mix.exs`).

## Quick start

```elixir
alias Amesio.V1.Client
alias Amesio.V1.Commands.ClientV1UsersWhoami

client = Client.new(api_key: System.fetch_env!("AMESIO_API_KEY"))

result = Client.send(client, ClientV1UsersWhoami.new(params: %{}))

IO.inspect(result.body)
```

The client talks to `https://api.amesio.com` unless you pass `:endpoint`.

## Authentication

| Option | Sent as | For |
|---|---|---|
| `:api_key` | `x-api-key: <key>` | Server-side code acting for your own workspace. Never ship a key to a browser or an app. |
| `:access_token` | `authorization: Bearer <token>` | An app's OAuth access token, for workspaces and people who installed it. |

An API key cannot book, move or cancel a booking, charge, or add a client: those take an app's access token.

To use another credential for one request, give it to `Client.send/3`:

```elixir
result = Client.send(client, ClientV1UsersWhoami.new(params: %{}), access_token: "<user-access-token>")
```

A credential given to `Client.send/3` (`:api_key` or `:access_token`, not both) replaces the client's for that request
only.

## Errors

`Client.send/3` raises a typed error on a non-2xx answer (pass `raise_on_error: false` to get the result instead):
`ValidationError` (400), `UnauthorizedError` (401), `ForbiddenError` (403), `NotFoundError` (404), `ConflictError`
(409), `RateLimitError` (429), `ServerError` (5xx) and `AmesioError`, all under `Amesio.V1.Error`, with `message`,
`status_code` and `body`.

```elixir
alias Amesio.V1.Commands.ClientV1WorkspacesReadWorkspaceBooking

try do
  Client.send(
    client,
    ClientV1WorkspacesReadWorkspaceBooking.new(
      params: %{"workspaceId" => "<workspace-id>", "bookingId" => "<booking-id>"}
    )
  )
rescue
  e in Amesio.V1.Error.NotFoundError -> IO.puts(e.message)
end
```

## Pagination

A list answers `{ "items": [...], "nextCursor": "..." }`. Send the same command again with `cursor` set to
`nextCursor` until it is absent:

```elixir
alias Amesio.V1.Commands.ClientV1WorkspacesReadWorkspaceBookings

Stream.unfold(:start, fn
  nil ->
    nil

  cursor ->
    query = if cursor == :start, do: %{"limit" => 100}, else: %{"limit" => 100, "cursor" => cursor}

    page =
      Client.send(
        client,
        ClientV1WorkspacesReadWorkspaceBookings.new(
          params: %{"workspaceId" => "<workspace-id>"},
          query: query
        )
      ).body

    {page["items"], page["nextCursor"]}
end)
|> Stream.flat_map(& &1)
|> Enum.each(fn booking -> IO.puts(booking["id"]) end)
```

For full usage and API reference, see the [documentation](https://amesio.com/business/docs/sdks/elixir).

## Telemetry

Every request this SDK sends carries an `X-User-Agent` header naming the SDK and its version, for example
`amesio-elixir/1.0.0`. Nothing else about
the machine it runs on is collected: never host names, internal IP addresses, directory paths, environment variables,
installed package lists, the language or runtime version, the operating system or the user.

Amesio uses this header only for maintaining API compatibility, debugging, and planning SDK deprecations. It keeps
only aggregate counts per software name and version, never stored with your account, API key or IP address. See the
[Privacy Policy](https://amesio.com/legal/privacy).

To turn it off, pass `telemetry_disabled: true` when you create the client, or set the environment variable
`AMESIO_TELEMETRY_DISABLED=1`.

For example:

```elixir
client =
  Client.new(
    api_key: System.fetch_env!("AMESIO_API_KEY"),
    telemetry_disabled: true
  )
```

## License

[Apache 2.0](https://github.com/amesio/amesio-elixir/blob/main/LICENSE)
