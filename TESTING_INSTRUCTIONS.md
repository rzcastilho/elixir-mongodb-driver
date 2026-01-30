# Testing Instructions for hoop.dev Fix

## Prerequisites

1. **Start hoop.dev connection** (in a separate terminal):
   ```bash
   hoop connect ro.people.admission.prod --port 27018
   ```
   Leave this running during the tests.

2. **Verify hoop.dev is listening**:
   ```bash
   nc -zv 127.0.0.1 27018
   # Should output: Connection to 127.0.0.1 27018 port [tcp/*] succeeded!
   ```

## Quick Test (Recommended)

### Step 1: Compile the project
```bash
mix deps.get
mix compile
```

### Step 2: Start IEx
```bash
iex -S mix
```

### Step 3: Test WITHOUT fix (should fail)
```elixir
# This should fail with "Authentication failed. 18"
{:ok, conn} = Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin"
)
```

Expected output:
```
{:error, %Mongo.Error{message: "auth failed for user noop: Authentication failed.", code: 18}}
```

### Step 4: Test WITH fix (should succeed)
```elixir
# This should succeed!
{:ok, conn} = Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true"
)

# Test the connection with a ping
Mongo.command(conn, ping: 1)
# Expected: {:ok, %{"ok" => 1.0}}

# Test a query (replace with your actual database/collection)
Mongo.find_one(conn, "positions_position_latest", %{})
# Expected: Returns a document or nil (not an auth error!)
```

## Automated Test Script

Run the provided test script:
```bash
elixir test_hoop_connection.exs
```

This will:
1. Test connection WITHOUT `authLegacyProtocol` (should fail)
2. Test connection WITH `authLegacyProtocol=true` (should succeed)
3. Run ping command
4. List databases
5. Query a collection

## Manual Verification Steps

### Verify the code changes are correct:

1. **Check connection state includes auth_legacy_protocol**:
   ```bash
   grep -A 5 "auth_legacy_protocol" lib/mongo/mongo_db_connection.ex
   ```
   Should show the field in the state map.

2. **Check URL parser supports authLegacyProtocol**:
   ```bash
   grep "authLegacyProtocol" lib/mongo/url_parser.ex
   ```
   Should show it in the `@mongo_options` map.

3. **Check auth.ex forces legacy protocol**:
   ```bash
   grep -A 5 "Force legacy protocol" lib/mongo/auth.ex
   ```
   Should show the code that sets `use_op_msg: false`.

### Enable debug logging to see protocol selection:

```elixir
# In IEx
Logger.configure(level: :debug)

# Then connect
{:ok, conn} = Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true"
)

# You should see logs like:
# [debug] MongoDB Auth: Using OP_QUERY protocol, namespace=admin.$cmd
```

## Expected Results

### ✅ Success Indicators:
- Connection establishes without authentication errors
- `Mongo.command(conn, ping: 1)` returns `{:ok, %{"ok" => 1.0}}`
- Database queries work (no authentication required errors)
- Debug logs show "Using OP_QUERY protocol" for auth commands

### ❌ Failure Indicators:
- Still getting "Authentication failed. 18" error
- Connection times out
- `Mongo.command(conn, ping: 1)` returns authentication error

## Troubleshooting

### Issue: "Connection to 127.0.0.1 27018 port refused"
**Solution**: Start hoop.dev connection first:
```bash
hoop connect ro.people.admission.prod --port 27018
```

### Issue: Still getting auth errors with authLegacyProtocol=true
**Check**:
1. Verify the code was recompiled: `mix clean && mix compile`
2. Check the URL is exactly: `?authSource=admin&authLegacyProtocol=true`
3. Verify in IEx that the option is parsed:
   ```elixir
   Mongo.UrlParser.parse_url("mongodb://noop:noop@127.0.0.1:27018/?authLegacyProtocol=true")
   ```

### Issue: mongosh works but driver doesn't (even with fix)
**Verify**:
1. Same credentials: `noop:noop`
2. Same database: Check `authSource=admin`
3. Same server: `127.0.0.1:27018`
4. hoop.dev connection is active (check `hoop status`)

## Comparison Test

### Test with mongosh (baseline):
```bash
mongosh "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin"
```
Should work ✓

### Test with driver (before fix):
```elixir
Mongo.start_link(url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin")
```
Should fail ✗

### Test with driver (after fix):
```elixir
Mongo.start_link(url: "mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true")
```
Should work ✓

## Next Steps After Successful Test

1. Update your application code to include `authLegacyProtocol=true`
2. Consider submitting a PR to the upstream repository
3. Document this in your team's setup guide
4. Test in your staging environment before production

## Contact

If tests fail, gather this information:
- Output of `mix --version`
- Output of `mongosh --version`
- Full error message
- Debug logs (enable with `Logger.configure(level: :debug)`)
- hoop.dev status (`hoop status`)

Then file an issue or contact support.
