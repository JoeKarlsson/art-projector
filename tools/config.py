"""Writes roku/components/Config.brs: the Immich address and the loops built in from loops.txt.

Usage: python3 tools/config.py <immich url or ""> <loops file>  (deploy.sh runs it)
loops.txt has one loop per line, "name url"; blank lines and # comments are skipped.
"""
import os
import sys


def read_loops(path):
    loops = []
    if not os.path.exists(path):
        return loops
    with open(path) as lines:
        for number, line in enumerate(lines, 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) != 2 or not parts[1].startswith(("http://", "https://")) or '"' in line:
                sys.exit(f"{path}:{number}: want 'name url', got: {line}")
            loops.append(parts)
    return loops


def config_brs(immich, loops):
    entries = ",\n".join(f'        {{ name: "{name}", url: "{url}" }}' for name, url in loops)
    return (
        f'function immichUrl() as String\n    return "{immich.rstrip("/")}"\nend function\n\n'
        f"function builtInLoops() as Object\n    return [\n{entries}\n    ]\nend function\n"
    )


if __name__ == "__main__":
    immich, path = sys.argv[1], sys.argv[2]
    loops = read_loops(path)
    if not immich and not loops:
        sys.exit(f"Nothing to play: set IMMICH_URL (loops sent by Home Assistant) or add loops to {path} (see loops.example.txt)")
    sys.stdout.write(config_brs(immich, loops))
    print(f"{len(loops)} built-in loops from {path}", file=sys.stderr)
