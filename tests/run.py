"""Runs Mythic+ Radar's tests under Lua 5.1, the version WoW 7.3.5 uses.

Each suite loads the addon (every Lua file its TOC lists) into a mock WoW client (mock_wow.lua)
and drives it; test_locale.lua checks the translations on their own.

    pip install -r tests/requirements.txt
    python tests/run.py
"""
import os
import sys

import lupa.lua51 as lupa

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.join(os.path.dirname(HERE), "MythicPlusRadar").replace("\\", "/")

# (test file, game locale, loaded after the mock client?)
SUITES = [
    ("test_radar.lua", "enUS", True),
    ("test_french.lua", "frFR", True),
    ("test_locale.lua", "frFR", False),
]


def read(name):
    with open(os.path.join(HERE, name), encoding="utf-8") as f:
        return f.read()


def run(test_file, locale, with_mock):
    source = (read("mock_wow.lua") + "\n" if with_mock else "") + read(test_file)
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    compile_lua = lua.execute("return function(source, name) return loadstring(source, name) end")
    compiled = compile_lua(source, "@" + test_file)
    # loadstring returns the chunk alone, or nil and the error.
    chunk, error = compiled if isinstance(compiled, tuple) else (compiled, None)
    if chunk is None:
        print(f"{test_file}: doesn't compile: {error}")
        return False
    try:
        chunk(ADDON, locale)
    except lupa.LuaError as e:
        print(f"{test_file}: {e}")
        return False
    return True


def main():
    failed = [name for name, locale, with_mock in SUITES if not run(name, locale, with_mock)]
    sys.stdout.flush()
    if failed:
        print("FAILED: " + ", ".join(failed))
        sys.exit(1)
    print("All suites passed.")


if __name__ == "__main__":
    main()
