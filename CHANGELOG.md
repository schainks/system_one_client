# Changelog

## 0.6.0 (unreleased)

### Added

- `provider: :nvidia` for NVIDIA's hosted Nemotron 3.5 Decision 8B
  (`POST https://integrate.api.nvidia.com/v1/systemone`, default model
  `nvidia/nemotron-3.5-decision-8b`, key from `api_key:` or `NVIDIA_API_KEY`). NVIDIA's
  schema takes text, so `state`, instructions and descriptions that are not strings are
  JSON-encoded. `images:` is not supported with this provider. Built from NVIDIA's API
  reference and not verified against the service
  ([#54](https://github.com/schainks/system_one_client/issues/54)).

### Changed

- `provider: :openrouter` now defaults to `typesafe/jev-1.14` (was `typesafe/jev-1.13`).
  Answers may differ from 1.13; pass `model: "typesafe/jev-1.13"` to keep the old model.

## 0.5.0 (2026-12-03)

### Added

- `provider: :azure_foundry` for Microsoft-Decision-1.1 in Microsoft Foundry. The endpoint
  is `url:` or `AZURE_FOUNDRY_ENDPOINT` plus `/providers/microsoft/v1/systemone`, and
  `model:` (your deployment name) is required, otherwise `{:error, :missing_model}`.
  `api_key:` or `AZURE_FOUNDRY_API_KEY` is sent in the `api-key` header; `bearer_token:` or
  `AZURE_FOUNDRY_BEARER_TOKEN` is sent as `Authorization: Bearer` (for Microsoft Entra ID).
  `images:` is not supported with this provider yet.
- `organization:` and `project:` options for `provider: :openai`, falling back to
  `OPENAI_ORG_ID` and `OPENAI_PROJECT_ID`. They are sent as the `OpenAI-Organization` and
  `OpenAI-Project` headers; unset or empty values send nothing, and neither value appears
  in telemetry or error terms.

### Changed

- `SystemOneClient.Provider` results carry a `headers` list of extra request headers.

## 0.4.0 (2026-11-14)

### Added

- `provider: :gemini` for Google's Gemini Decisions API (`POST /v1beta/decisions`, default
  model `gemini-decision-1`, `GEMINI_API_KEY` sent as `x-goog-api-key`). Requests are
  reshaped by `SystemOneClient.Wire.GeminiDecisions`; answers already match the System One
  shape, so questions and answer structs are the same as for every other provider.
- `images:` works with `provider: :gemini`: PNG, JPEG, WebP, HEIC, HEIF, GIF, BMP and TIFF
  data URLs, up to 100 MiB in total, sent as `image` blocks before the state.
- `provider: :flide` for self-hosted [Flide](https://github.com/OmniJev/flide) servers:
  URL from `url:` or `FLIDE_URL` (default `http://localhost:8000/v1/systemone`), optional
  key from `api_key:` or `FLIDE_API_KEY`, no default model, and `images:` passed as the
  top-level `images` array.

### Changed

- `SystemOneClient.Provider` results can carry `auth: {:header, name, value}` as well as
  `{:bearer, key}`, and `wire: :gemini_decisions`.

## 0.3.0 (2026-10-13)

### Added

- `images:` option for image inputs with `provider: :openai` and `provider: :cloudflare`.
  Images are base64 data URLs; `SystemOneClient.image_data_url/2` builds one from bytes.
  OpenAI receives them as `input_image` parts before the state text; Clef receives its
  top-level `images` array. Both see the images before the state.
- `SystemOneClient.Images` validates images before any request: data URLs only (no remote
  URLs), plus Clef's limits of 4 PNG, JPEG or WebP images, 4 MiB each and 8 MiB in total.
  Other providers return `{:error, {:unsupported_option, :images, provider}}`.
- Telemetry metadata includes `image_count`.

## 0.2.0 (2026-10-12)

### Added

- `provider: :openai` for OpenAI's Decisions API (`POST /v1/decisions`, default model
  `gpt-6-luna`, `OPENAI_API_KEY`). Requests and responses are translated to and from the
  System One shape by `SystemOneClient.Wire.OpenAIDecisions`, so questions and answer
  structs are the same as for every other provider. Score legends carry your own level
  text, as with TypeSafe.
- `SystemOneClient.Answer.Refusal` for a question the model declines to answer; the other
  answers in the request are still returned.
- Typespecs for the public API, including `t:SystemOneClient.option/0`,
  `t:SystemOneClient.options/0`, `t:SystemOneClient.error/0` and
  `t:SystemOneClient.Provider.name/0`; checked with Dialyzer in CI.
- Doctests on `validate_questions/1`, `Answer.parse/1`, `Provider.resolve/1` and the
  OpenAI request encoder, and grouped modules in the docs.

### Changed

- `SystemOneClient.Provider` results carry a `wire` field (`:system_one` or
  `:openai_decisions`).
- The Hex package links to this changelog.

## 0.1.0 (2026-10-08)

- `SystemOneClient` behaviour with `evaluate/3`, `validate_questions/1`, and a dispatcher
  that picks the implementation from `opts[:client]` or app env.
- `SystemOneClient.HTTP`: Req-based client with retries on 429/529/502/503/504 and transport
  errors, `Retry-After` and `retry-after-ms` support, 2 s default receive timeout.
- `SystemOneClient.Provider`: `:typesafe`, `:cloudflare` (Clef and Clef-flash, `result`
  envelope), `:openrouter`, `:compatible` (any `/v1/systemone` URL, e.g. CLM).
- `SystemOneClient.Answer.{Choice, Noul, Score}` with full probability distributions and
  validation of non-numeric probabilities and non-map answer payloads.
- `SystemOneClient.Stub` for offline tests.
- Telemetry `[:system_one_client, :request, *]` without state, questions, or keys.
