#!/usr/bin/env python3
"""Print the ids of the nodes and ways that OPL ways and relations on stdin refer to, for osmium getid."""

import sys


def references(line: str) -> set[str]:
    """Ids such as n123 or w456. Relations inside relations are left out: they add no geometry."""
    kind = line[:1]
    fields = line.split()
    if kind == "w":
        # Nn1,n2,n3 (each may be followed by its location, "x…y…")
        nodes = next((f[1:] for f in fields if f.startswith("N")), "")
        return {n.split("x")[0] for n in nodes.split(",") if n}
    if kind == "r":
        # Mw1@outer,n2@label
        members = next((f[1:] for f in fields if f.startswith("M")), "")
        return {m.split("@")[0] for m in members.split(",") if m[:1] in ("n", "w")}
    return set()


def main() -> int:
    ids: set[str] = set()
    for line in sys.stdin:
        ids |= references(line)
    sys.stdout.writelines(f"{i}\n" for i in sorted(ids))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
