# Connection Test Example
#
# This file demonstrates the exact connection code to use with hoop.dev
# after the auth_legacy_protocol fix has been applied.
#
# Prerequisites:
# 1. hoop.dev connection must be active: hoop connect ro.people.admission.prod --port 27018
# 2. Project must be compiled: mix compile
#
# Run this in IEx: iex -S mix

defmodule HoopConnectionTest do
  @moduledoc """
  Test module for verifying hoop.dev connection with the new auth_legacy_protocol fix.
  """

  @doc """
  Test connection WITHOUT the fix (should fail with auth error).
  """
  def test_without_fix do
    IO.puts("\n=== Test WITHOUT auth_legacy_protocol ===")
    IO.puts("Expected: Authentication failure")

    url = "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin"
    IO.puts("URL: #{url}\n")

    case Mongo.start_link(url: url, name: :test_no_fix) do
      {:ok, _conn} ->
        IO.puts("✗ UNEXPECTED: Connection succeeded (should have failed)")
        Mongo.stop(:test_no_fix)
        :unexpected_success

      {:error, %Mongo.Error{code: 18} = error} ->
        IO.puts("✓ EXPECTED: Authentication failed")
        IO.puts("   Error: #{error.message}")
        :expected_failure

      {:error, error} ->
        IO.puts("✗ Other error: #{inspect(error)}")
        :other_error
    end
  end

  @doc """
  Test connection WITH the fix (should succeed).
  """
  def test_with_fix do
    IO.puts("\n=== Test WITH auth_legacy_protocol=true ===")
    IO.puts("Expected: Successful connection and authentication")

    url = "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true"
    IO.puts("URL: #{url}\n")

    case Mongo.start_link(url: url, name: :test_with_fix) do
      {:ok, conn} ->
        IO.puts("✓ Connection succeeded!")

        # Test 1: Ping
        IO.puts("\n  Testing ping...")
        case Mongo.command(conn, ping: 1) do
          {:ok, %{"ok" => ok}} when ok == 1 or ok == 1.0 ->
            IO.puts("  ✓ Ping successful")

          {:error, error} ->
            IO.puts("  ✗ Ping failed: #{inspect(error)}")
        end

        # Test 2: List databases
        IO.puts("\n  Testing listDatabases...")
        case Mongo.command(conn, listDatabases: 1) do
          {:ok, %{"databases" => databases}} ->
            IO.puts("  ✓ Found #{length(databases)} databases")
            Enum.each(databases, fn db ->
              IO.puts("     - #{db["name"]}")
            end)

          {:error, error} ->
            IO.puts("  ✗ listDatabases failed: #{inspect(error)}")
        end

        # Test 3: Query a collection
        IO.puts("\n  Testing collection query (rh_prod_2.positions_position_latest)...")
        case Mongo.find_one(conn, "positions_position_latest", %{}, database: "rh_prod_2") do
          doc when is_map(doc) ->
            IO.puts("  ✓ Query succeeded, found document")

          nil ->
            IO.puts("  ✓ Query succeeded (collection empty or doesn't exist)")

          {:error, %{code: 13}} ->
            IO.puts("  ℹ Query requires authentication - but auth worked! Collection issue.")

          {:error, error} ->
            IO.puts("  ✗ Query failed: #{inspect(error)}")
        end

        Mongo.stop(conn)
        IO.puts("\n✓ All tests completed, connection closed")
        :success

      {:error, error} ->
        IO.puts("✗ UNEXPECTED: Connection failed")
        IO.puts("   Error: #{inspect(error)}")
        :unexpected_failure
    end
  end

  @doc """
  Test using keyword list configuration instead of URL.
  """
  def test_keyword_list do
    IO.puts("\n=== Test WITH auth_legacy_protocol (keyword list) ===")

    opts = [
      hostname: "127.0.0.1",
      port: 27018,
      database: "rh_prod_2",
      username: "noop",
      password: "noop",
      auth_source: "admin",
      auth_legacy_protocol: true,  # The fix!
      name: :test_keyword
    ]

    IO.puts("Options: #{inspect(opts, limit: :infinity)}\n")

    case Mongo.start_link(opts) do
      {:ok, conn} ->
        IO.puts("✓ Connection succeeded!")

        case Mongo.command(conn, ping: 1) do
          {:ok, _} -> IO.puts("✓ Ping successful")
          {:error, error} -> IO.puts("✗ Ping failed: #{inspect(error)}")
        end

        Mongo.stop(conn)
        :success

      {:error, error} ->
        IO.puts("✗ Connection failed: #{inspect(error)}")
        :failure
    end
  end

  @doc """
  Run all tests in sequence.
  """
  def run_all_tests do
    IO.puts("""
    ╔═══════════════════════════════════════════════════════════╗
    ║  MongoDB hoop.dev Connection Test Suite                  ║
    ║  Testing auth_legacy_protocol fix                         ║
    ╚═══════════════════════════════════════════════════════════╝
    """)

    # Check if hoop.dev is running
    case :gen_tcp.connect(~c"127.0.0.1", 27018, [], 1000) do
      {:ok, socket} ->
        :gen_tcp.close(socket)
        IO.puts("✓ hoop.dev connection detected on port 27018\n")

      {:error, _} ->
        IO.puts("""
        ✗ ERROR: Cannot connect to port 27018

        Please start hoop.dev connection first:
          hoop connect ro.people.admission.prod --port 27018
        """)

        :not_running
    end

    # Run tests
    test_without_fix()
    Process.sleep(500)

    test_with_fix()
    Process.sleep(500)

    test_keyword_list()

    IO.puts("""

    ╔═══════════════════════════════════════════════════════════╗
    ║  Test Suite Complete                                      ║
    ╚═══════════════════════════════════════════════════════════╝
    """)
  end
end

# Usage instructions:
#
# In IEx, run:
#   HoopConnectionTest.run_all_tests()
#
# Or run individual tests:
#   HoopConnectionTest.test_with_fix()
#   HoopConnectionTest.test_keyword_list()
