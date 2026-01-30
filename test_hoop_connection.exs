#!/usr/bin/env elixir

# Test script for hoop.dev connection with the auth_legacy_protocol fix

IO.puts("=== MongoDB hoop.dev Connection Test ===\n")

# Add the project to the code path
Code.prepend_path("_build/dev/lib/mongodb_driver/ebin")
Code.prepend_path("_build/dev/lib/db_connection/ebin")
Code.prepend_path("_build/dev/lib/decimal/ebin")
Code.prepend_path("_build/dev/lib/bson/ebin")

# Test 1: Connection without auth_legacy_protocol (should fail)
IO.puts("Test 1: Connecting WITHOUT auth_legacy_protocol (expected to fail)...")
IO.puts("URL: mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin")

case Mongo.start_link(url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin") do
  {:ok, conn} ->
    IO.puts("✓ Connection succeeded (unexpected!)")

    case Mongo.command(conn, ping: 1) do
      {:ok, _} -> IO.puts("✓ Ping succeeded")
      {:error, error} -> IO.puts("✗ Ping failed: #{inspect(error)}")
    end

    Mongo.stop(conn)

  {:error, error} ->
    IO.puts("✗ Connection failed (expected): #{inspect(error)}")
end

IO.puts("\n" <> String.duplicate("-", 60) <> "\n")

# Test 2: Connection with auth_legacy_protocol (should succeed)
IO.puts("Test 2: Connecting WITH auth_legacy_protocol=true (expected to succeed)...")
IO.puts("URL: mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true")

case Mongo.start_link(url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true") do
  {:ok, conn} ->
    IO.puts("✓ Connection succeeded!")

    # Test ping
    IO.puts("\nTesting ping command...")
    case Mongo.command(conn, ping: 1) do
      {:ok, result} ->
        IO.puts("✓ Ping succeeded: #{inspect(result)}")
      {:error, error} ->
        IO.puts("✗ Ping failed: #{inspect(error)}")
    end

    # Test database list
    IO.puts("\nTesting listDatabases command...")
    case Mongo.command(conn, listDatabases: 1) do
      {:ok, result} ->
        databases = result["databases"] || []
        IO.puts("✓ Found #{length(databases)} databases")
        if length(databases) > 0 do
          IO.puts("  Databases: #{Enum.map_join(databases, ", ", fn db -> db["name"] end)}")
        end
      {:error, error} ->
        IO.puts("✗ listDatabases failed: #{inspect(error)}")
    end

    # Try to query a collection (if database exists)
    IO.puts("\nTesting collection query...")
    case Mongo.find_one(conn, "positions_position_latest", %{}) do
      {:ok, doc} when is_map(doc) ->
        IO.puts("✓ Query succeeded, found document")
      nil ->
        IO.puts("✓ Query succeeded, no documents found (collection may be empty)")
      {:error, error} ->
        IO.puts("✗ Query failed: #{inspect(error)}")
    end

    Mongo.stop(conn)
    IO.puts("\n✓ Connection closed successfully")

  {:error, error} ->
    IO.puts("✗ Connection failed (unexpected!): #{inspect(error)}")
end

IO.puts("\n" <> String.duplicate("=", 60))
IO.puts("Test complete!")
