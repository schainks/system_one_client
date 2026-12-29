defmodule SystemOneClient.ProviderTest do
  use ExUnit.Case, async: true
  alias SystemOneClient.Provider

  describe "resolve/1" do
    test "typesafe is the default: api.typesafe.ai, jev-latest, bearer from opts or env" do
      assert {:ok, p} = Provider.resolve(api_key: "k")
      assert p.provider == :typesafe
      assert p.url == "https://api.typesafe.ai/v1/systemone"
      assert p.model == "jev-latest"
      assert p.auth == {:bearer, "k"}
      assert p.envelope == :top_level
    end

    test "typesafe without a key is an error" do
      assert {:error, :missing_api_key} =
               Provider.resolve(provider: :typesafe, api_key: nil, env: %{})
    end

    test "cloudflare builds the account-scoped Workers AI url and unwraps result" do
      assert {:ok, p} =
               Provider.resolve(provider: :cloudflare, account_id: "acc123", api_key: "cf")

      assert p.url ==
               "https://api.cloudflare.com/client/v4/accounts/acc123/ai/run/@cf/cloudflare/clef"

      assert p.model == "@cf/cloudflare/clef"
      assert p.auth == {:bearer, "cf"}
      assert p.envelope == :cloudflare_result
    end

    test "cloudflare clef-flash via model option, and account id from env" do
      env = %{"CLOUDFLARE_ACCOUNT_ID" => "envacc", "CLOUDFLARE_API_TOKEN" => "envtok"}

      assert {:ok, p} = Provider.resolve(provider: :cloudflare, model: "clef-flash", env: env)

      assert p.url =~ "/accounts/envacc/ai/run/@cf/cloudflare/clef-flash"
      assert p.auth == {:bearer, "envtok"}
    end

    test "cloudflare without an account id is an error" do
      assert {:error, :missing_account_id} =
               Provider.resolve(provider: :cloudflare, api_key: "cf", env: %{})
    end

    test "openrouter decisions endpoint with its default model" do
      assert {:ok, p} = Provider.resolve(provider: :openrouter, api_key: "or")
      assert p.url == "https://openrouter.ai/api/alpha/decisions"
      assert p.model == "typesafe/jev-1.14"
      assert p.envelope == :top_level
    end

    test "openrouter takes an explicit model over its default" do
      assert {:ok, p} =
               Provider.resolve(provider: :openrouter, api_key: "or", model: "typesafe/jev-1.13")

      assert p.model == "typesafe/jev-1.13"
    end

    test "openai decisions endpoint, its default model, and its wire format" do
      assert {:ok, p} = Provider.resolve(provider: :openai, api_key: "sk")
      assert p.url == "https://api.openai.com/v1/decisions"
      assert p.model == "gpt-6-luna"
      assert p.auth == {:bearer, "sk"}
      assert p.wire == :openai_decisions

      assert {:ok, %{auth: {:bearer, "envkey"}}} =
               Provider.resolve(provider: :openai, env: %{"OPENAI_API_KEY" => "envkey"})

      assert {:error, :missing_api_key} = Provider.resolve(provider: :openai, env: %{})
    end

    test "openai organization and project: options win over the environment, blanks send nothing" do
      env = %{"OPENAI_API_KEY" => "k", "OPENAI_ORG_ID" => "org-env", "OPENAI_PROJECT_ID" => ""}

      assert {:ok, %{headers: [{"openai-organization", "org-env"}]}} =
               Provider.resolve(provider: :openai, env: env)

      assert {:ok, %{headers: headers}} =
               Provider.resolve(
                 provider: :openai,
                 env: env,
                 organization: "org-opt",
                 project: "proj"
               )

      assert headers == [{"openai-organization", "org-opt"}, {"openai-project", "proj"}]
      assert {:ok, %{headers: []}} = Provider.resolve(provider: :openai, api_key: "k", env: %{})
    end

    test "organization and project are ignored by other providers" do
      assert {:ok, %{headers: []}} =
               Provider.resolve(
                 provider: :typesafe,
                 api_key: "k",
                 organization: "o",
                 project: "p"
               )
    end

    test "gemini decisions endpoint, its default model, and the x-goog-api-key header" do
      assert {:ok, p} = Provider.resolve(provider: :gemini, api_key: "g")
      assert p.url == "https://generativelanguage.googleapis.com/v1beta/decisions"
      assert p.model == "gemini-decision-1"
      assert p.auth == {:header, "x-goog-api-key", "g"}
      assert p.wire == :gemini_decisions
      assert p.envelope == :top_level

      assert {:ok, %{auth: {:header, "x-goog-api-key", "envkey"}}} =
               Provider.resolve(provider: :gemini, env: %{"GEMINI_API_KEY" => "envkey"})

      assert {:error, :missing_api_key} = Provider.resolve(provider: :gemini, env: %{})
    end

    test "nvidia systemone endpoint, its default model, bearer auth and its wire format" do
      assert {:ok, p} = Provider.resolve(provider: :nvidia, api_key: "nv")
      assert p.provider == :nvidia
      assert p.url == "https://integrate.api.nvidia.com/v1/systemone"
      assert p.model == "nvidia/nemotron-3.5-decision-8b"
      assert p.auth == {:bearer, "nv"}
      assert p.wire == :nvidia_system_one
      assert p.envelope == :top_level
      assert p.headers == []
    end

    test "nvidia reads NVIDIA_API_KEY, and api_key, url and model options win" do
      env = %{"NVIDIA_API_KEY" => "envkey"}

      assert {:ok, %{auth: {:bearer, "envkey"}}} = Provider.resolve(provider: :nvidia, env: env)

      assert {:ok, %{auth: {:bearer, "optkey"}, url: "https://proxy.example/s1", model: "m"}} =
               Provider.resolve(
                 provider: :nvidia,
                 env: env,
                 api_key: "optkey",
                 url: "https://proxy.example/s1",
                 model: "m"
               )

      assert {:error, :missing_api_key} = Provider.resolve(provider: :nvidia, env: %{})
    end

    test "every other provider uses the system one wire format" do
      for provider <- [:typesafe, :openrouter] do
        assert {:ok, %{wire: :system_one}} = Provider.resolve(provider: provider, api_key: "k")
      end

      assert {:ok, %{wire: :system_one}} =
               Provider.resolve(provider: :cloudflare, api_key: "k", account_id: "a")

      assert {:ok, %{wire: :system_one}} =
               Provider.resolve(provider: :compatible, url: "http://x", env: %{})
    end

    test "flide defaults to its local server, with no key and no model required" do
      assert {:ok, p} = Provider.resolve(provider: :flide, env: %{})
      assert p.provider == :flide
      assert p.url == "http://localhost:8000/v1/systemone"
      assert p.auth == nil
      assert p.model == nil
      assert p.wire == :system_one
      assert p.envelope == :top_level

      assert {:ok, %{url: "http://gpu:9000/v1/systemone", auth: {:bearer, "k"}, model: "m"}} =
               Provider.resolve(
                 provider: :flide,
                 url: "http://gpu:9000/v1/systemone",
                 api_key: "k",
                 model: "m"
               )
    end

    test "flide reads FLIDE_URL and FLIDE_API_KEY, and explicit options win over them" do
      env = %{"FLIDE_URL" => "http://env-host:8000/v1/systemone", "FLIDE_API_KEY" => "envkey"}

      assert {:ok, %{url: "http://env-host:8000/v1/systemone", auth: {:bearer, "envkey"}}} =
               Provider.resolve(provider: :flide, env: env)

      assert {:ok, %{url: "http://opt-host/v1/systemone", auth: {:bearer, "optkey"}}} =
               Provider.resolve(
                 provider: :flide,
                 env: env,
                 url: "http://opt-host/v1/systemone",
                 api_key: "optkey"
               )

      assert {:ok, %{url: "http://localhost:8000/v1/systemone", auth: nil}} =
               Provider.resolve(
                 provider: :flide,
                 env: %{"FLIDE_URL" => "", "FLIDE_API_KEY" => ""}
               )
    end

    test "azure_foundry builds the url from the endpoint and sends the key as api-key" do
      env = %{"AZURE_FOUNDRY_ENDPOINT" => "https://r.services.ai.azure.com/"}

      assert {:ok, p} =
               Provider.resolve(provider: :azure_foundry, model: "dep", api_key: "k", env: env)

      assert p.provider == :azure_foundry
      assert p.url == "https://r.services.ai.azure.com/providers/microsoft/v1/systemone"
      assert p.auth == {:header, "api-key", "k"}
      assert p.model == "dep"
      assert p.wire == :system_one
      assert p.envelope == :top_level
    end

    test "azure_foundry auth precedence: bearer_token, api_key, then the environment" do
      env = %{
        "AZURE_FOUNDRY_API_KEY" => "envkey",
        "AZURE_FOUNDRY_BEARER_TOKEN" => "envtok"
      }

      base = [provider: :azure_foundry, model: "d", url: "http://x", env: env]

      assert {:ok, %{auth: {:bearer, "tok"}}} =
               Provider.resolve([bearer_token: "tok", api_key: "k"] ++ base)

      assert {:ok, %{auth: {:header, "api-key", "k"}}} = Provider.resolve([api_key: "k"] ++ base)
      assert {:ok, %{auth: {:header, "api-key", "envkey"}}} = Provider.resolve(base)

      assert {:ok, %{auth: {:bearer, "envtok"}}} =
               Provider.resolve(Keyword.put(base, :env, Map.delete(env, "AZURE_FOUNDRY_API_KEY")))
    end

    test "azure_foundry url option wins over the endpoint variable" do
      env = %{"AZURE_FOUNDRY_ENDPOINT" => "https://env.example"}

      assert {:ok, %{url: "https://opt.example/x"}} =
               Provider.resolve(
                 provider: :azure_foundry,
                 model: "d",
                 api_key: "k",
                 url: "https://opt.example/x",
                 env: env
               )
    end

    test "azure_foundry requires a url, a model and a credential" do
      env = %{"AZURE_FOUNDRY_ENDPOINT" => "https://e.example"}

      assert {:error, :missing_url} =
               Provider.resolve(provider: :azure_foundry, model: "d", api_key: "k", env: %{})

      assert {:error, :missing_model} =
               Provider.resolve(provider: :azure_foundry, api_key: "k", env: env)

      assert {:error, :missing_model} =
               Provider.resolve(provider: :azure_foundry, model: "", api_key: "k", env: env)

      assert {:error, :missing_api_key} =
               Provider.resolve(provider: :azure_foundry, model: "d", env: env)
    end

    test "compatible requires a url and accepts no key (self-hosted)" do
      assert {:ok, p} =
               Provider.resolve(
                 provider: :compatible,
                 url: "http://localhost:8700/v1/systemone",
                 env: %{}
               )

      assert p.auth == nil
      assert p.model == nil
      assert {:error, :missing_url} = Provider.resolve(provider: :compatible, env: %{})
    end

    test "explicit url and model always win" do
      assert {:ok, p} =
               Provider.resolve(
                 api_key: "k",
                 url: "https://proxy.example/s1",
                 model: "jev-2026-09"
               )

      assert p.url == "https://proxy.example/s1" and p.model == "jev-2026-09"
    end

    test "unknown provider is an error" do
      assert {:error, {:unknown_provider, :nope}} = Provider.resolve(provider: :nope)
    end
  end

  describe "unwrap/2" do
    test "top_level returns the body as is" do
      assert {:ok, %{"answers" => %{}}} = Provider.unwrap(:top_level, %{"answers" => %{}})
    end

    test "cloudflare_result unwraps a successful envelope and surfaces errors" do
      body = %{
        "success" => true,
        "errors" => [],
        "result" => %{"answers" => %{"q" => %{}}, "model" => "clef"}
      }

      assert {:ok, %{"answers" => %{"q" => %{}}, "model" => "clef"}} =
               Provider.unwrap(:cloudflare_result, body)

      failed = %{
        "success" => false,
        "errors" => [%{"code" => 7000, "message" => "No route"}],
        "result" => nil
      }

      assert {:error, {:provider_error, [%{"code" => 7000, "message" => "No route"}]}} =
               Provider.unwrap(:cloudflare_result, failed)
    end
  end
end
