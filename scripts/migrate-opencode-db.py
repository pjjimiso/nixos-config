#!/usr/bin/env python3
"""Copy OpenCode V2 history to its default database before switching the Nix profile."""

import argparse
import os
import sqlite3
import sys
import tempfile
from contextlib import closing
from itertools import zip_longest
from pathlib import Path


def check_stopped():
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid == os.getuid() and (proc / "comm").read_bytes().strip() == b"opencode":
                sys.exit(f"OpenCode is running (PID {proc.name}). Close clients and run `opencode service stop`.")
        except (FileNotFoundError, ProcessLookupError):
            continue


def check_destination(destination):
    for suffix in ("", "-wal", "-shm", "-journal"):
        path = Path(str(destination) + suffix)
        if os.path.lexists(path):
            sys.exit(f"Refusing to overwrite {path}. Inspect existing history before switching.")


def verify(source, copy):
    if copy.execute("PRAGMA integrity_check").fetchall() != [("ok",)]:
        sys.exit("Integrity check failed on the copy.")

    counts = {}
    for table in ("session_v2", "session_message", "session_part"):
        query = f"SELECT * FROM {table} ORDER BY rowid"
        count = 0
        for original, copied in zip_longest(source.execute(query), copy.execute(query)):
            if original != copied:
                sys.exit(f"History mismatch in {table}.")
            count += 1
        counts[table] = count
    return counts


def main():
    argparse.ArgumentParser(description=__doc__).parse_args()
    os.umask(0o077)
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    if not data_home.is_absolute():
        sys.exit("XDG_DATA_HOME must be an absolute path.")
    directory = data_home / "opencode"
    source = directory / "opencode2.db"
    destination = directory / "opencode.db"
    if os.environ.get("OPENCODE_DB") not in (None, source.name, str(source)):
        sys.exit(f"Unexpected OPENCODE_DB override. Expected {source}.")
    if source.is_symlink() or not source.is_file():
        sys.exit(f"Expected a regular file at {source}.")
    check_destination(destination)
    check_stopped()

    with tempfile.TemporaryDirectory(dir=directory, prefix=".migration-") as tmp:
        staged = Path(tmp) / destination.name
        with closing(sqlite3.connect(source.as_uri() + "?mode=ro", uri=True)) as db:
            version = db.execute("PRAGMA data_version").fetchone()
            with closing(sqlite3.connect(staged)) as target:
                db.backup(target)

            # Verify the closed main file alone, including all committed WAL data.
            with closing(sqlite3.connect(staged.as_uri() + "?immutable=1", uri=True)) as copy:
                counts = verify(db, copy)
            check_stopped()
            if db.execute("PRAGMA data_version").fetchone() != version:
                sys.exit("Source changed during migration. Stop all writers and retry.")
            check_destination(destination)
            os.link(staged, destination)  # Atomic and fails if the destination appeared.

    print(f"Verified {counts['session_v2']} sessions, {counts['session_message']} messages, "
          f"and {counts['session_part']} parts in {destination}.")
    print(f"Kept {source}. Switch your Nix configuration before reopening OpenCode.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, sqlite3.Error) as error:
        sys.exit(f"Migration failed: {error}")
