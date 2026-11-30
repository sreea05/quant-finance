# VS Code

The repository includes VS Code settings (`.vscode/`), so the editor uses the
same tools and versions as the `just` recipes and CI. This guide covers what
they set up and how to use them day to day.

## Setup

1. Follow [Getting started](../README.md#getting-started) first, including
   `just install`. The settings point at tools inside `python/.venv`, which
   that command creates.
2. Install **gdb** (`sudo apt install gdb` on Debian/Ubuntu). It is needed for
   C++ debugging.
3. Open the **repository root** in VS Code (`code .`), not `cpp/` or `python/`.
4. Install the recommended extensions when VS Code asks (or run
   **Extensions: Show Recommended Extensions**):

   | Extension | Used for |
   |-----------|----------|
   | C/C++ (`ms-vscode.cpptools`) | C++ IntelliSense, formatting and debugging (gdb) |
   | CMake Tools (`ms-vscode.cmake-tools`) | Configuring and building with the CMake presets |
   | C++ TestMate (`matepek.vscode-catch2-test-adapter`) | C++ tests in the Testing panel |
   | Python (`ms-python.python`) | Python IntelliSense, pytest and debugging |
   | Ruff (`charliermarsh.ruff`) | Python formatting and lint |

**`VCPKG_ROOT` must be visible to VS Code.** CMake reads it to find the C++
libraries. If VS Code is started from a desktop launcher it may not load the
profile file where you exported it, and configuring fails with
`Could not find a package configuration file provided by "GTest"` or similar.
Either start VS Code from a terminal with `code .`, or export `VCPKG_ROOT` in
`~/.profile` (read at login) and log out and back in.

**Opening the folder runs the Set up task** (`.vscode/tasks.json`), which runs
two tasks in order:

1. **Install dependencies**: `just install`, which creates or updates
   `python/.venv` and the C++ libraries. It is quick when nothing has changed.
2. **CMake: configure**: configures the selected CMake preset through CMake
   Tools. It runs only if the install succeeded.

CMake Tools is set not to configure by itself when the folder opens, because it
would not wait for the install. The first time you open the repository no
preset is selected yet, so step 2 does not configure anything: pick a preset
in the status bar, then run **Tasks: Run Task → Set up** (or **CMake:
Configure**). VS Code remembers the preset after that.

VS Code runs the task only in a trusted workspace and only if automatic tasks
are allowed: if it does not run, run **Tasks: Manage Automatic Tasks** and
choose **Allow Automatic Tasks**.

## What the settings do

| Setting | Effect |
|---------|--------|
| Formatting on save | C++ uses `python/.venv/bin/clang-format` with `cpp/.clang-format`; Python uses the venv's ruff with `python/ruff.toml`. Saved files therefore pass the pre-commit and CI format checks. |
| Organise imports on save | Python imports are sorted when you save explicitly (Ctrl+S), not on auto-save. |
| CMake Tools | Uses `cpp/` as the source folder, the venv's CMake and the presets in `cpp/CMakePresets.json`. Does not configure when the folder opens (see [Setup](#setup)). Builds go to the same `cpp/build/<preset>/` folders as the `just` recipes, so either can be used. |
| Python interpreter | `python/.venv/bin/python`. |
| pytest | Enabled, run from `python/`. |
| CTest in the Testing panel | Turned off, so C++ tests are listed once (by TestMate) rather than twice. |

## Building

Either run `just cpp-build-debug` / `just cpp-build-release` in the terminal, or
use CMake Tools: pick the `debug` or `release` preset in the status bar, then
click **Build** (or press F7).

Building also updates the extension that Python imports; see
[How Python gets the C++ code](developing.md#how-python-gets-the-c-code).

## Running tests

Open the **Testing** panel (the flask icon). It shows two kinds of test.

### C++ tests (TestMate)

TestMate lists the test executables it finds under
`cpp/build/debug/` and `cpp/build/release/`, grouped like this:

```
[debug] unit_tests
[debug] integration_tests
[release] unit_tests
[release] integration_tests
```

- **Nothing listed?** Tests appear only after a build. Run
  `just cpp-build-debug` (or `-release`); TestMate notices new executables
  automatically.
- **Run** a test, suite or executable with the ▷ button, or right-click → **Run
  Test**. TestMate runs the executable directly; it does not rebuild first, so
  build after editing code.
- **Debug** with right-click → **Debug Test**. Use the `[debug]` entries:
  release builds have no debug information, so breakpoints and variables do not
  work there.
- Sanitizer builds (`asan`, `tsan`) are not listed; run them with
  `just cpp-test-asan` and `just cpp-test-tsan`.

`just cpp-test-*` (which uses CTest) is still the reference: CI runs those
recipes, not the editor.

### Python tests

Listed under `tests/unit` and `tests/integration`. They import the compiled
extension, so **build first**. Otherwise discovery fails with
`ImportError: cannot import name 'example' from 'quant_finance._core'`. After building,
click **Refresh Tests** in the panel.

Run and debug them with the ▷ button or right-click, as for C++ tests.
Debugging here debugs the Python code only; for the C++ underneath, see below.

## Debugging C++ called from Python

The **Attach to pybind11 extension** configuration (Run and Debug panel)
attaches gdb to a running Python process.

1. `just cpp-build-debug`
2. In a terminal: `cd python && PYTHONPATH=src uv run python`
3. Set breakpoints in the C++ files. They can be set before the extension is
   loaded; gdb binds them when it is.
4. Start **Attach to pybind11 extension** and pick the Python process from the
   list (type `python` to filter it).
5. Call your function from the Python prompt; execution stops at the
   breakpoint.

On Ubuntu, attaching to a running process is restricted by default, so the
attach fails (`ptrace: Operation not permitted`) or VS Code asks for superuser
access. Instead, allow attaching until the next reboot with:

```bash
echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope
```

## Inspecting Eigen matrices

Both debug configurations (TestMate's and the attach one) load
`cpp/gdb/eigen_printers.py`. Eigen matrices and vectors, including
`qf::math::matrix` and `qf::math::vector`, then show their values as a grid in
the **Variables** panel and on hover, instead of Eigen's internal fields. Large
matrices are cut to 12×12. `Eigen::Ref` parameters (such as `mat` in
`scale_matrix`) and block expressions such as `mat.block(...)` still show
Eigen's internal fields.

The script also adds gdb commands. Type them in the **Debug Console** with the
`-exec` prefix:

| Command | Shows |
|---------|-------|
| `-exec pmat mat` | The whole matrix |
| `-exec pmat mat[1:3, :]` | A NumPy-style slice (`mat[0, :]`, `mat[:, 2]`, …) |
| `-exec eshape mat` | Rows × columns |
| `-exec pdiag mat` | The main diagonal |
| `-exec pnorm mat` | The Frobenius norm (L2 norm for a vector) |
| `-exec pstat mat` | Min, max, mean and norm |

These need a debug build: in release builds most local variables are optimised
away.
