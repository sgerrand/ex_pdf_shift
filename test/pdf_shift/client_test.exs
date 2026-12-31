defmodule PDFShift.ClientTest do
  use ExUnit.Case, async: true

  import Req.Test, only: [verify_on_exit!: 1]

  alias PDFShift.Client

  setup :verify_on_exit!

  setup do
    {:ok, config: %PDFShift.Config{api_key: "test_api_key", base_url: "http://localhost"}}
  end

  describe "get/3" do
    test "handles successful response", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/test-endpoint"}
        body = Req.Test.raw_body(conn)
        assert body == ""

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.resp(200, Jason.encode!(%{success: true, data: "test"}))
      end)

      {:ok, response} =
        Client.get(config, "/test-endpoint", retry: false)

      assert response.status == 200
      assert response.body["success"] == true
      assert response.body["data"] == "test"
    end

    test "handles error response", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/test-endpoint"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.resp(401, Jason.encode!(%{success: false, error: "Invalid API key"}))
      end)

      assert {:error, "Invalid API key"} ==
               Client.get(config, "/test-endpoint", retry: fn _attempt, _error -> false end)
    end

    test "handles network errors", %{config: config} do
      Req.Test.expect(Client, &Req.Test.transport_error(&1, :nxdomain))

      assert {:error, %Req.TransportError{__exception__: true, reason: :nxdomain}} ==
               Client.get(
                 config,
                 "/test-endpoint",
                 retry: fn _attempt, _error -> false end
               )
    end

    test "handles binary error body containing JSON", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/test-endpoint"}

        conn
        |> Plug.Conn.put_resp_content_type("text/plain")
        |> Plug.Conn.resp(422, ~s({"error":"Conversion failed"}))
      end)

      assert {:error, "Conversion failed"} ==
               Client.get(config, "/test-endpoint", retry: fn _attempt, _error -> false end)
    end

    test "handles binary error body that is not JSON", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/test-endpoint"}

        conn
        |> Plug.Conn.put_resp_content_type("text/plain")
        |> Plug.Conn.resp(503, "Service Unavailable")
      end)

      assert {:error, "Unknown error"} ==
               Client.get(config, "/test-endpoint", retry: fn _attempt, _error -> false end)
    end

    test "uses safe_transient retry strategy outside of test mode", %{config: config} do
      Application.delete_env(:pdf_shift, :test_mode)
      on_exit(fn -> Application.put_env(:pdf_shift, :test_mode, true) end)

      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/test-endpoint"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.resp(200, Jason.encode!(%{success: true}))
      end)

      assert {:ok, response} = Client.get(config, "/test-endpoint")
      assert response.status == 200
    end
  end

  describe "post/4" do
    test "handles successful response", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"POST", "/test-endpoint"}
        body = Req.Test.raw_body(conn)
        assert Jason.decode!(body) == %{"key" => "value"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.resp(200, Jason.encode!(%{success: true, data: "test"}))
      end)

      {:ok, response} =
        Client.post(config, "/test-endpoint", %{key: "value"}, retry: false)

      assert response.status == 200
      assert response.body["success"] == true
      assert response.body["data"] == "test"
    end

    test "handles error response", %{config: config} do
      Req.Test.expect(Client, fn conn ->
        assert {conn.method, conn.request_path} == {"POST", "/test-endpoint"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.resp(401, Jason.encode!(%{success: false, error: "Invalid API key"}))
      end)

      assert {:error, "Invalid API key"} ==
               Client.post(config, "/test-endpoint", %{}, retry: fn _attempt, _error -> false end)
    end

    test "handles network errors", %{config: config} do
      Req.Test.expect(Client, &Req.Test.transport_error(&1, :nxdomain))

      assert {:error, %Req.TransportError{__exception__: true, reason: :nxdomain}} ==
               Client.post(
                 config,
                 "/test-endpoint",
                 %{},
                 retry: fn _attempt, _error -> false end
               )
    end
  end
end
