defmodule SystemOneClient.Wire.NvidiaSystemOneTest do
  use ExUnit.Case, async: true

  alias SystemOneClient.Wire.NvidiaSystemOne, as: Wire

  @model "nvidia/nemotron-3.5-decision-8b"

  defp encode_question(question) do
    with {:ok, body} <- Wire.encode_request("s", %{"q" => question}, @model),
         do: {:ok, body.questions["q"]}
  end

  describe "encode_request/3 state and model" do
    test "a string state passes through and any other state becomes its JSON text" do
      assert {:ok, %{state: "I was charged twice.", model: @model}} =
               Wire.encode_request("I was charged twice.", %{}, @model)

      assert {:ok, %{state: ~s({"ticket":"down"})}} =
               Wire.encode_request(%{ticket: "down"}, %{}, @model)

      assert {:ok, %{state: ~s(["a",1])}} = Wire.encode_request(["a", 1], %{}, @model)
    end

    test "a nil model is left out" do
      assert {:ok, body} = Wire.encode_request("s", %{}, nil)
      assert body == %{state: "s", questions: %{}}
    end
  end

  describe "encode_request/3 questions" do
    test "string and atom keys give the same body" do
      with_strings = %{
        "n" => %{
          "type" => "noul",
          "instructions" => "Urgent?",
          "criteria" => %{"true" => "Yes", "false" => "No"}
        },
        "c" => %{"type" => "choice", "criteria" => %{"a" => "First"}},
        "s" => %{"type" => "score", "criteria" => ["Low", "High"]}
      }

      with_atoms = %{
        n: %{type: :noul, instructions: "Urgent?", criteria: %{true: "Yes", false: "No"}},
        c: %{type: :choice, criteria: %{a: "First"}},
        s: %{type: :score, criteria: ["Low", "High"]}
      }

      assert {:ok, body} = Wire.encode_request("s", with_strings, @model)
      assert {:ok, ^body} = Wire.encode_request("s", with_atoms, @model)

      assert body.questions == %{
               "n" => %{
                 type: "noul",
                 instructions: "Urgent?",
                 criteria: %{"true" => "Yes", "false" => "No"}
               },
               "c" => %{type: "choice", criteria: %{"a" => "First"}},
               "s" => %{type: "score", criteria: ["Low", "High"]}
             }
    end

    test "instructions and descriptions that are not strings become JSON text" do
      assert {:ok, %{instructions: ~s({"ask":"Urgent?"}), criteria: %{"true" => ~s(["now"])}}} =
               encode_question(%{
                 "type" => "noul",
                 "instructions" => %{"ask" => "Urgent?"},
                 "criteria" => %{"true" => ["now"]}
               })

      assert {:ok, %{criteria: %{"a" => ~s({"means":"first"})}}} =
               encode_question(%{"type" => "choice", "criteria" => %{"a" => %{means: "first"}}})

      assert {:ok, %{criteria: [~s({"level":"low"}), "High"]}} =
               encode_question(%{"type" => "score", "criteria" => [%{level: "low"}, "High"]})
    end

    test "false is a value, not an absent field" do
      assert {:ok, %{instructions: "false", criteria: %{"false" => "false"}}} =
               encode_question(%{
                 "type" => "noul",
                 "instructions" => false,
                 "criteria" => %{"false" => false}
               })
    end

    test "nil instructions count as absent and are not sent" do
      assert {:ok, question} =
               encode_question(%{
                 "type" => "choice",
                 "instructions" => nil,
                 "criteria" => %{"a" => "First"}
               })

      assert question == %{type: "choice", criteria: %{"a" => "First"}}

      assert {:error, {:invalid_question, "q", :missing_criteria}} =
               encode_question(%{"type" => "noul", "instructions" => nil})
    end

    test "noul criteria drop nil descriptions" do
      assert {:ok, question} =
               encode_question(%{"type" => "noul", "criteria" => %{"true" => "Yes", false: nil}})

      assert question == %{type: "noul", criteria: %{"true" => "Yes"}}
    end

    test "noul criteria with nothing left are not sent, and need instructions beside them" do
      for criteria <- [%{}, %{"true" => nil}, %{true: nil, false: nil}] do
        assert {:ok, question} =
                 encode_question(%{
                   "type" => "noul",
                   "instructions" => "Urgent?",
                   "criteria" => criteria
                 })

        assert question == %{type: "noul", instructions: "Urgent?"}

        assert {:error, {:invalid_question, "q", :missing_criteria}} =
                 encode_question(%{"type" => "noul", "criteria" => criteria})
      end
    end

    test "a nil choice description becomes an empty string" do
      assert {:ok, %{criteria: %{"a" => "First", "b" => ""}}} =
               encode_question(%{"type" => "choice", "criteria" => %{"a" => "First", "b" => nil}})
    end

    test "a choice list of strings, atoms and numbers becomes a map with empty descriptions" do
      assert {:ok, question} =
               encode_question(%{"type" => "choice", "criteria" => ["a", :b, 3, 1.5]})

      assert question.criteria == %{"a" => "", "b" => "", "3" => "", "1.5" => ""}
    end

    test "score criteria keep their order, and a nil level becomes an empty string" do
      assert {:ok, %{criteria: ["Zulu", "", "Alpha"]}} =
               encode_question(%{"type" => "score", "criteria" => ["Zulu", nil, "Alpha"]})
    end
  end

  describe "encode_request/3 rejections" do
    test "a choice or score with no criteria or empty criteria" do
      for type <- ["choice", "score"], criteria <- [nil, %{}, []] do
        assert {:error, {:invalid_question, "q", :missing_criteria}} =
                 encode_question(%{
                   "type" => type,
                   "instructions" => "?",
                   "criteria" => criteria
                 })
      end

      assert {:error, {:invalid_question, "q", :missing_criteria}} =
               encode_question(%{"type" => "choice", "instructions" => "?"})
    end

    test "a noul with neither instructions nor criteria" do
      assert {:error, {:invalid_question, "q", :missing_criteria}} =
               encode_question(%{"type" => "noul"})
    end

    test "criteria of the wrong shape are an error, not a raise" do
      bad = [
        {"choice", [%{"value" => "a"}]},
        {"choice", ["a", nil]},
        {"choice", [["a"]]},
        {"choice", ["a" | "b"]},
        {"choice", "a"},
        {"choice", 1},
        {"choice", %{{:a, 1} => "First"}},
        {"choice", %{nil => "First"}},
        {"choice", %{%{} => "First"}},
        {"choice", ~D[2026-01-01]},
        {"score", %{"0" => "Low"}},
        {"score", "Low"},
        {"score", ["Low" | "High"]},
        {"noul", ["Yes", "No"]},
        {"noul", "Yes"},
        {"noul", ~D[2026-01-01]}
      ]

      for {type, criteria} <- bad do
        assert {:error, {:invalid_question, "q", :missing_criteria}} ==
                 encode_question(%{
                   "type" => type,
                   "instructions" => "?",
                   "criteria" => criteria
                 }),
               "#{type} with #{inspect(criteria)}"
      end
    end

    test "a question that is not a map" do
      for question <- ["noul", nil, [type: "noul"]] do
        assert {:error, {:invalid_question, "q", :not_a_map}} = encode_question(question)
      end
    end

    test "an unknown type, whatever its shape" do
      for type <- ["guess", nil, %{}, {:noul}] do
        assert {:error, {:invalid_question, "q", :unknown_type}} =
                 encode_question(%{"type" => type, "instructions" => "?"})
      end
    end
  end
end
