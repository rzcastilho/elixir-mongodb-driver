# hoop.dev Authentication Fix - Usage Guide

## Problem Solved

This fix resolves the authentication failure when connecting to MongoDB through hoop.dev gateway proxy. The issue was that the driver was using the modern OP_MSG protocol format, while hoop.dev proxy expects the legacy OP_QUERY format to properly intercept and translate credentials.

## Solution

A new configuration option `auth_legacy_protocol` has been added that forces the driver to use the legacy OP_QUERY protocol for authentication commands only, while keeping the modern OP_MSG protocol for all data operations.

## How to Use

### Option 1: Keyword List Configuration

```elixir
{:ok, conn} = Mongo.start_link([
  hostname: "127.0.0.1",
  port: 27018,
  database: "rh_prod_2",
  username: "noop",
  password: "noop",
  auth_source: "admin",
  auth_legacy_protocol: true  # This is the fix!
])

# Now you can query data
conn
|> Mongo.find("positions_position_latest", %{})
|> Enum.to_list()
```

### Option 2: Connection URL

```elixir
url = "mongodb://noop:noop@127.0.0.1:27018/rh_prod_2?directConnection=true&authSource=admin&authLegacyProtocol=true"

{:ok, conn} = Mongo.start_link(url: url)

# Query data
conn
|> Mongo.find("positions_position_latest", %{})
|> Enum.to_list()
```

### Option 3: In Application Configuration

```elixir
# config/config.exs or config/dev.exs
config :my_app, MyApp.Repo,
  hostname: "127.0.0.1",
  port: 27018,
  database: "rh_prod_2",
  username: "noop",
  password: "noop",
  auth_source: "admin",
  auth_legacy_protocol: true

# In your application
defmodule MyApp.Repo do
  use Mongo, otp_app: :my_app
end
```

## Testing the Fix

### Step 1: Start hoop.dev connection

```bash
hoop connect ro.people.admission.prod --port 27018
```

### Step 2: Test with IEx

```elixir
# Start IEx with the project
iex -S mix

# Connect with legacy protocol enabled
{:ok, conn} = Mongo.start_link([
  hostname: "127.0.0.1",
  port: 27018,
  database: "rh_prod_2",
  username: "noop",
  password: "noop",
  auth_source: "admin",
  auth_legacy_protocol: true
])

# Test authentication succeeded
Mongo.command(conn, ping: 1)
# Expected: {:ok, %{"ok" => 1.0}}

# Test data query
Mongo.find_one(conn, "positions_position_latest", %{})
# Expected: Returns a document or nil (not an authentication error)
```

### Step 3: Enable Debug Logging (Optional)

To see which protocol is being used:

```elixir
# In config/config.exs
config :logger, level: :debug

# In your console
Logger.configure(level: :debug)

# Then connect - you'll see logs like:
# [debug] MongoDB Auth: Using OP_QUERY protocol, namespace=admin.$cmd
```

## What Changed Internally

1. **Authentication Protocol**: When `auth_legacy_protocol: true` is set, authentication commands (`saslStart`, `saslContinue`) use the legacy OP_QUERY format with namespace strings (e.g., `"admin.$cmd"`).

2. **Data Operations**: All data operations (find, insert, update, delete, etc.) continue using the modern OP_MSG protocol for optimal performance.

3. **Backward Compatibility**: The option defaults to `false`, so existing connections to direct MongoDB servers continue working without any changes.

## Performance Impact

**None for data operations.** The legacy protocol is only used during the authentication handshake (3 commands total). All subsequent operations use the modern OP_MSG protocol, which is more efficient.

## When to Use This Option

Use `auth_legacy_protocol: true` when:
- ✅ Connecting through hoop.dev gateway
- ✅ Connecting through other authentication proxies that intercept credentials
- ✅ You get "Authentication failed. 18" errors but mongosh works
- ✅ The proxy translates credentials transparently

Do NOT use this option when:
- ❌ Connecting directly to MongoDB Atlas
- ❌ Connecting to MongoDB on your own infrastructure
- ❌ Using SSH port forwarding (use real credentials instead)

## Files Modified

1. `lib/mongo/mongo_db_connection.ex` - Added `auth_legacy_protocol` field to connection state
2. `lib/mongo/url_parser.ex` - Added URL parameter support for `authLegacyProtocol`
3. `lib/mongo/auth.ex` - Modified to force legacy protocol when option is enabled
4. `lib/mongo_db_connection/utils.ex` - Added debug logging for protocol selection
5. `README.md` - Added documentation with examples

## Troubleshooting

### Issue: Still getting authentication errors

**Check:**
1. Is `auth_legacy_protocol: true` actually being passed?
2. Is `auth_source: "admin"` set correctly?
3. Is the hoop.dev connection active? (Check with `hoop status`)
4. Enable debug logging to verify OP_QUERY is being used

### Issue: Works in mongosh but not with driver even with fix

**Possible causes:**
1. Different credentials being used
2. Different database being accessed
3. hoop.dev connection dropped - restart it

### Issue: Authentication works but queries fail

This means the fix worked! The authentication succeeded. Query failures are a separate issue - check:
1. Correct database name
2. Collection exists
3. User has read permissions

## Support

If you continue experiencing issues after applying this fix:

1. Enable debug logging and capture the logs
2. Compare with mongosh connection logs
3. File an issue at: https://github.com/zookzook/elixir-mongodb-driver/issues

Include:
- Driver version
- MongoDB version
- hoop.dev version
- Full error message
- Connection options used
- Debug logs (with credentials redacted)
