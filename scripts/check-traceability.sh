#!/bin/sh
# Fail if a success criterion in any spec is not cited by any test.
# A citation is the criterion id (for example "SC-5" or "MB-SC-1") in a
# test's name. An id with a prefix is only matched with that prefix.
set -eu
cd "$(dirname "$0")/.."

TESTS="Packages/NowPlayingCore/Tests"

missing=0
for spec in specs/*/spec.md; do
    for id in $(grep -oE '^- \*\*([A-Z]+-)?SC-[0-9]+\*\*' "$spec" | grep -oE '([A-Z]+-)?SC-[0-9]+' | sort -u); do
        # Not preceded by a letter or hyphen, so "SC-1" is not satisfied by "MB-SC-1".
        if ! grep -rqE "@Test\(\"([^\"]*[^A-Za-z\"-])?$id\b" "$TESTS"; then
            echo "not covered by a test: $id ($spec)"
            missing=1
        fi
    done
done

if [ "$missing" -eq 0 ]; then
    echo "every success criterion is cited by a test"
fi
exit "$missing"
