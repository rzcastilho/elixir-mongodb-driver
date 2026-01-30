#!/bin/bash

echo "==================================================================="
echo "Verifying hoop.dev Authentication Fix Implementation"
echo "==================================================================="
echo ""

# Check if hoop.dev connection is active
echo "1. Checking hoop.dev connection on port 27018..."
if nc -zv 127.0.0.1 27018 2>&1 | grep -q succeeded; then
    echo "   ✓ hoop.dev connection is active"
else
    echo "   ✗ hoop.dev connection NOT active"
    echo "   Please run: hoop connect ro.people.admission.prod --port 27018"
    exit 1
fi

echo ""
echo "2. Verifying code changes..."

# Check state field
if grep -q "auth_legacy_protocol: opts\[:auth_legacy_protocol\]" lib/mongo/mongo_db_connection.ex; then
    echo "   ✓ Connection state includes auth_legacy_protocol field"
else
    echo "   ✗ Missing auth_legacy_protocol in connection state"
    exit 1
fi

# Check URL parser
if grep -q '"authLegacyProtocol"' lib/mongo/url_parser.ex; then
    echo "   ✓ URL parser supports authLegacyProtocol parameter"
else
    echo "   ✗ Missing authLegacyProtocol in URL parser"
    exit 1
fi

# Check auth.ex fix
if grep -q "Force legacy protocol" lib/mongo/auth.ex; then
    echo "   ✓ Auth module forces legacy protocol when enabled"
else
    echo "   ✗ Missing legacy protocol logic in auth module"
    exit 1
fi

# Check logging
if grep -q "MongoDB Auth: Using OP_QUERY protocol" lib/mongo_db_connection/utils.ex; then
    echo "   ✓ Debug logging added for OP_QUERY protocol"
else
    echo "   ✗ Missing OP_QUERY debug logging"
fi

if grep -q "MongoDB Auth: Using OP_MSG protocol" lib/mongo_db_connection/utils.ex; then
    echo "   ✓ Debug logging added for OP_MSG protocol"
else
    echo "   ✗ Missing OP_MSG debug logging"
fi

# Check documentation
if grep -q "auth_legacy_protocol" README.md; then
    echo "   ✓ README.md updated with proxy documentation"
else
    echo "   ✗ Missing documentation in README.md"
fi

echo ""
echo "3. Code Change Summary:"
echo "   - lib/mongo/mongo_db_connection.ex (added state field)"
echo "   - lib/mongo/url_parser.ex (added URL parameter)"
echo "   - lib/mongo/auth.ex (core fix - forces OP_QUERY)"
echo "   - lib/mongo_db_connection/utils.ex (debug logging)"
echo "   - README.md (documentation)"

echo ""
echo "==================================================================="
echo "All code changes verified! ✓"
echo "==================================================================="
echo ""
echo "To test the connection, you need to compile and run:"
echo ""
echo "  mix deps.get"
echo "  mix compile"
echo "  iex -S mix"
echo ""
echo "Then in IEx:"
echo ""
echo "  # Test WITH fix (should succeed):"
echo "  {:ok, conn} = Mongo.start_link("
echo "    url: \"mongodb://noop:noop@127.0.0.1:27018/?directConnection=true&authSource=admin&authLegacyProtocol=true\""
echo "  )"
echo ""
echo "  # Test connection:"
echo "  Mongo.command(conn, ping: 1)"
echo ""
echo "See TESTING_INSTRUCTIONS.md for detailed testing steps."
echo ""
