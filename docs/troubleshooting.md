# Troubleshooting

Find the message you see below. Problems specific to the editor are in
[vscode.md](vscode.md).

## Setup and builds

| You see | Fix |
|---------|-----|
| `VCPKG_ROOT: set VCPKG_ROOT to your vcpkg directory`, or CMake: `Could not find a package configuration file provided by "GTest"` | `VCPKG_ROOT` is not set in this shell. Export it (see [Getting started](../README.md#getting-started)). |
| `…/python/.venv/bin/…: No such file or directory` | Dependencies are not installed. Run `just install`. |
| `python/.venv` or `cpp/vcpkg_installed` is gone after `just clean` | `just clean` deletes everything the build and tools create. Run `just install` again. |
| `The lockfile at uv.lock needs to be updated` | `python/pyproject.toml` changed without re-locking. Run `cd python && uv lock`, then commit `uv.lock`. |

## Commits and checks

| You see | Fix |
|---------|-----|
| A commit is refused: `C++ format …Failed` or `Python format …Failed` | Run `just cpp-format` / `just py-format` (and `just py-lint-fix` for lint), `git add` the changes, and commit again. |
| `Failed minimum line coverage (got …)`, or `Required test coverage of 100% not reached` | Add tests for the uncovered lines. The report lists them: open `cpp/coverage/html/index.html` or `python/coverage/html/index.html`. |
| `Stubs are out of date: the build regenerated them` | A binding changed and the stubs were not committed. Commit the changed files in `python/src/quant_finance/_core/`. |
| `bound in _core.<name> but not used by <name>.py` | A binding has no Python wrapper; write one ([step 4](adding-a-feature.md#4-write-the-python-wrapper)). |
| ruff: `` `quant_finance._core` is banned `` | Use the public wrapper in `quant_finance` instead of the bindings. |
| `just cpp-docs`: `error: … is not documented` (or `are not documented`) | Add the missing Doxygen comment, `@param` or `@return` ([writing-docs.md](writing-docs.md#c-doxygen)). |
| `doxygen: command not found` (from `just cpp-docs` or `just check`) | Install Doxygen and Graphviz (`sudo apt install doxygen graphviz`). |

## Running the code

| You see | Fix |
|---------|-----|
| `ImportError: cannot import name … from 'quant_finance._core'` | The extension is not built. Run `just cpp-build`. |
| Python does not see a C++ change | Rebuild, then restart Python ([why](architecture.md#how-python-gets-the-c-code)). |
| `TypeError: …incompatible function arguments` when passing an array | The array would need a copy; pass a C-contiguous `float64` numpy array ([why](architecture.md#passing-arrays-between-c-and-python)). |
| `ThreadSanitizer: unexpected memory mapping` | Your kernel uses more address randomisation than TSan supports. Run `sudo sysctl vm.mmap_rnd_bits=28` (until reboot), as CI does. |

## CI fails without a code change

| You see | Fix |
|---------|-----|
| New compiler warnings | An update to the runner image (`ubuntu-24.04`) brought a newer compiler. Fix the warnings. |
| `py-stubs-check` fails | A tool update changed the stubs. Run `just cpp-build` and commit the stubs. |
| vcpkg download errors | Re-run the job. If it keeps failing, delete the cache under **Actions → Caches**. |

## Finding the cause of a bug

- **Step through the code:** use the debugger in VS Code, for C++ tests and
  for C++ called from Python ([vscode.md](vscode.md#debugging-c-called-from-python)).
- **Crashes, memory errors or data races:** run `just cpp-test asan` or
  `just cpp-test tsan`.
- **See the C++ log messages:** turn them on from Python:

  ```python
  import logging
  from quant_finance.logger import Level, Logger

  logging.basicConfig(level=logging.DEBUG)
  Logger.get().set_level(Level.DEBUG)
  ```
