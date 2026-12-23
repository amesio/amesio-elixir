# Copyright (c) Amesio <support@amesio.com>

defmodule Amesio.V1.Error do
  @moduledoc """
  Typed error structs for the Amesio API.
  """

  defmodule AmesioError do
    @moduledoc "Base error for all Amesio API errors."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 0),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule ValidationError do
    @moduledoc "Raised when the request input is invalid (400)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 400),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule UnauthorizedError do
    @moduledoc "Raised when authentication fails (401)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 401),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule ForbiddenError do
    @moduledoc "Raised when the user lacks permission (403)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 403),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule NotFoundError do
    @moduledoc "Raised when the resource is not found (404)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 404),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule ConflictError do
    @moduledoc "Raised when a resource conflict occurs (409)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 409),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule RateLimitError do
    @moduledoc "Raised when the rate limit is exceeded (429)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 429),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end

  defmodule ServerError do
    @moduledoc "Raised when the server encounters an error (5xx)."
    defexception [:message, :status_code, :body]

    @type t :: %__MODULE__{
      message: String.t(),
      status_code: integer(),
      body: any()
    }

    @impl true
    def exception(opts) do
      %__MODULE__{
        message: Keyword.get(opts, :message, ""),
        status_code: Keyword.get(opts, :status_code, 500),
        body: Keyword.get(opts, :body, nil)
      }
    end
  end
end
