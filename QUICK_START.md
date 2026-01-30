# Quick Start: hoop.dev Connection Fix

## TL;DR

**Problem**: Driver can't authenticate through hoop.dev
**Solution**: Add `authLegacyProtocol=true` to your connection

## Before Fix ❌

```elixir
# This FAILS with "Authentication failed. 18"
Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?authSource=admin"
)
```

## After Fix ✅

```elixir
# This WORKS!
Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?authSource=admin&authLegacyProtocol=true"
)
```

## That's It!

Just add `&authLegacyProtocol=true` to your connection URL.

---

## Alternative: Keyword List

```elixir
Mongo.start_link([
  hostname: "127.0.0.1",
  port: 27018,
  database: "rh_prod_2",
  username: "noop",
  password: "noop",
  auth_source: "admin",
  auth_legacy_protocol: true  # <- Add this line
])
```

---

## Test It

```bash
# 1. Start hoop.dev
hoop connect ro.people.admission.prod --port 27018

# 2. Compile
mix compile

# 3. Test in IEx
iex -S mix
```

```elixir
# In IEx
{:ok, conn} = Mongo.start_link(
  url: "mongodb://noop:noop@127.0.0.1:27018/?authSource=admin&authLegacyProtocol=true"
)

# Should return: {:ok, #PID<...>}

# Test it works
Mongo.command(conn, ping: 1)
# Should return: {:ok, %{"ok" => 1.0}}
```

---

## More Details

See:
- **IMPLEMENTATION_SUMMARY.md** - Complete overview
- **TESTING_INSTRUCTIONS.md** - Detailed testing
- **HOOP_FIX_USAGE.md** - Usage examples
- **README.md** - Updated documentation

## Verify Installation

```bash
./verify_fix.sh
```

Should show all green checkmarks ✓

---

**Questions?** Check IMPLEMENTATION_SUMMARY.md or TESTING_INSTRUCTIONS.md
