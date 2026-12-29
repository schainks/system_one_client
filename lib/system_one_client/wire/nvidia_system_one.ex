defmodule SystemOneClient.Wire.NvidiaSystemOne do
  @moduledoc """
  Request translation for NVIDIA's hosted Nemotron Decision API (`POST /v1/systemone`).

  NVIDIA speaks the System One format, but its schema types `state`, `instructions` and
  every criteria description as a string, while System One allows any JSON there. The
  response needs no translation, so only the request is mapped:

  | System One | NVIDIA |
  | --- | --- |
  | `state` (any JSON) | `state` (text; non-string state is JSON-encoded) |
  | `instructions` | the same, left out when absent or nil |
  | `noul` criteria `true` / `false` | the same; nil descriptions are dropped, and `criteria` is left out when none remain |
  | `choice` `criteria: %{value => description}` | the same; a missing description is `""` |
  | `choice` `criteria: [value]` | `criteria: %{value => ""}` |
  | `score` `criteria: [description]` | the same; a nil level is `""` |

  Non-string instructions and descriptions are JSON-encoded. NVIDIA's schema has no field
  for images.

  Questions that NVIDIA's schema rejects for missing criteria fail here, as
  `{:error, {:invalid_question, id, :missing_criteria}}`: a `choice` or `score` with none,
  and a `noul` with neither instructions nor criteria. Criteria of the wrong shape, such as
  a string for a `choice` or a map for a `score`, return the same error.
  """

  @doc """
  Builds the `/v1/systemone` request body.

  A badly shaped question returns an error and never raises. A state, instruction or
  description that Jason cannot encode, such as a tuple, does raise, as it does for the
  other wire modules.

      iex> {:ok, body} =
      ...>   SystemOneClient.Wire.NvidiaSystemOne.encode_request(
      ...>     %{"ticket" => "I was charged twice."},
      ...>     %{"urgent" => %{"type" => "noul", "instructions" => "Is this urgent?"}},
      ...>     "nvidia/nemotron-3.5-decision-8b"
      ...>   )
      iex> body
      %{
        model: "nvidia/nemotron-3.5-decision-8b",
        state: ~s({"ticket":"I was charged twice."}),
        questions: %{"urgent" => %{type: "noul", instructions: "Is this urgent?"}}
      }
  """
  @spec encode_request(term(), map(), String.t() | nil) :: {:ok, map()} | {:error, term()}
  def encode_request(state, questions, model) do
    questions
    |> Enum.reduce_while({:ok, %{}}, fn {id, q}, {:ok, acc} ->
      id = to_string(id)

      case encode_question(q) do
        {:ok, encoded} -> {:cont, {:ok, Map.put(acc, id, encoded)}}
        {:error, reason} -> {:halt, {:error, {:invalid_question, id, reason}}}
      end
    end)
    |> case do
      {:ok, encoded} ->
        {:ok, maybe_put(%{state: text(state), questions: encoded}, :model, model)}

      error ->
        error
    end
  end

  defp encode_question(q) when is_map(q) do
    instructions = q |> get(:instructions) |> optional_text()

    with {:ok, type} <- type(get(q, :type)),
         {:ok, criteria} <- criteria(type, get(q, :criteria)),
         :ok <- answerable(type, instructions, criteria) do
      {:ok,
       %{type: type}
       |> maybe_put(:instructions, instructions)
       |> maybe_put(:criteria, criteria)}
    end
  end

  defp encode_question(_q), do: {:error, :not_a_map}

  defp type(type) when type in ["noul", "choice", "score"], do: {:ok, type}
  defp type(type) when type in [:noul, :choice, :score], do: {:ok, Atom.to_string(type)}
  defp type(_type), do: {:error, :unknown_type}

  defp criteria("noul", nil), do: {:ok, nil}

  defp criteria("noul", criteria) when is_non_struct_map(criteria) do
    described =
      for key <- [true, false],
          description = criteria |> get(key) |> optional_text(),
          into: %{},
          do: {Atom.to_string(key), description}

    {:ok, if(described == %{}, do: nil, else: described)}
  end

  defp criteria("choice", criteria)
       when is_non_struct_map(criteria) and map_size(criteria) > 0 do
    if Enum.all?(criteria, fn {value, _} -> option?(value) end),
      do: {:ok, Map.new(criteria, fn {value, d} -> {to_string(value), description(d)} end)},
      else: {:error, :missing_criteria}
  end

  defp criteria("choice", [_ | _] = criteria) do
    if not List.improper?(criteria) and Enum.all?(criteria, &option?/1),
      do: {:ok, Map.new(criteria, &{to_string(&1), ""})},
      else: {:error, :missing_criteria}
  end

  defp criteria("score", [_ | _] = criteria) do
    if List.improper?(criteria),
      do: {:error, :missing_criteria},
      else: {:ok, Enum.map(criteria, &description/1)}
  end

  defp criteria(_type, _criteria), do: {:error, :missing_criteria}

  # NVIDIA answers a `noul` that has neither with a 400.
  defp answerable("noul", nil, nil), do: {:error, :missing_criteria}
  defp answerable(_type, _instructions, _criteria), do: :ok

  # An option's name: nil would be sent as "", which names nothing.
  defp option?(nil), do: false
  defp option?(value), do: is_binary(value) or is_atom(value) or is_number(value)

  defp description(value), do: optional_text(value) || ""

  defp optional_text(nil), do: nil
  defp optional_text(value), do: text(value)

  defp text(value) when is_binary(value), do: value
  defp text(value), do: Jason.encode!(value)

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  # Question maps may use string or atom keys ("type" / :type, "true" / :true).
  defp get(map, key) when is_atom(key), do: Map.get(map, Atom.to_string(key), Map.get(map, key))
end
