#!/usr/bin/env python3
"""Patch the upstream SwiftPizza sample for the L-280 minimal test.

Changes (and only these):
1. Remove the `aps-environment` (push) key from both .entitlements files.
   Free (Personal Team) provisioning cannot use the push capability, and a
   locally started/updated Live Activity does not need it.
   App Groups entries are kept as-is.
2. In ContentView.swift:
   - Replace the deprecated `contentState:` Activity.request form with the
     current `content: ActivityContent(state:staleDate:)` form.
   - Replace `pushType: .token` with `pushType: nil` (local updates only).

Usage: patch_sample.py <sample-root>
Exits non-zero if an expected pattern is not found, so a silent no-op
patch fails the build instead of passing unnoticed.
"""
import plistlib
import sys
from pathlib import Path

root = Path(sys.argv[1])

ent_files = [
    root / "iOS16-Live-Activities" / "iOS16-Live-Activities.entitlements",
    root / "WidgetDemoExtension.entitlements",
]
for path in ent_files:
    with path.open("rb") as f:
        data = plistlib.load(f)
    removed = data.pop("aps-environment", None)
    print(f"{path.name}: aps-environment removed: {removed!r}; keys now: {sorted(data)}")
    if removed is None:
        print(f"ERROR: aps-environment not found in {path}", file=sys.stderr)
        sys.exit(1)
    with path.open("wb") as f:
        plistlib.dump(data, f)

swift_path = root / "iOS16-Live-Activities" / "ContentView.swift"
src = swift_path.read_text()

old = "contentState: initialContentState,"
new = "content: ActivityContent(state: initialContentState, staleDate: nil),"
count = src.count(old)
print(f"contentState legacy form occurrences: {count}")
if count != 1:
    print("ERROR: expected exactly 1 legacy contentState call", file=sys.stderr)
    sys.exit(1)
src = src.replace(old, new)

count = src.count("pushType: .token")
print(f"pushType: .token occurrences: {count}")
if count < 1:
    print("ERROR: no pushType: .token found", file=sys.stderr)
    sys.exit(1)
src = src.replace("pushType: .token", "pushType: nil")

swift_path.write_text(src)
print("Patch OK")
