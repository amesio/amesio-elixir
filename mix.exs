defmodule Amesio.MixProject do
  use Mix.Project

  def project do
    [
      app: :amesio,
      version: "1.0.8",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Elixir SDK for the Amesio public API",
      package: package(),
      source_url: "https://github.com/amesio/amesio-elixir",
      homepage_url: "https://amesio.com/business/docs/sdks/elixir"
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Exact versions, as every published SDK pins: a dependency release reaches
  # users through an SDK release. Req 0.7 stops auto-decoding archive and
  # compressed bodies (GHSA-655f-mp8p-96gv, fixed in 0.6.1). Mint is not called
  # directly: the entry keeps Finch on a release past 1.10.2 and its
  # response-smuggling and memory-exhaustion advisories (review DEPX-4/5).
  defp deps do
    [
      {:req, "== 0.7.5"},
      {:mint, "== 1.12.0"},
      {:jason, "== 1.4.5"}
    ]
  end

  defp package do
    [
      licenses: ["Apache-2.0"],
      links: %{
        "GitHub" => "https://github.com/amesio/amesio-elixir",
        "Docs" => "https://amesio.com/business/docs/sdks/elixir"
      }
    ]
  end
end
