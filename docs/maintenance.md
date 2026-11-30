# Maintaining the repository

For maintainers: keeping dependencies and tools up to date, releasing a
version, and the GitHub settings the repository relies on.

## Routine tasks

| Task | When | How |
|------|------|-----|
| Merge dependency updates | Weekly, when Dependabot opens PRs | [Dependency updates](#dependency-updates) |
| Update the C++ libraries | Every few months | [C++ libraries](#c-libraries) |
| Update tools Dependabot can't | Every few months | [Manual versions](#manual-versions) |
| Add a new Python version | Each October, when CPython releases one | [Python versions](#python-versions) |
| Drop an old Python version | When it reaches end of life | [Python versions](#python-versions) |
| Release a version | When you decide to | [Releasing a version](#releasing-a-version) |

Only adopt new versions that are **at least two weeks old**. Dependabot already
waits 14 days.

## Dependency updates

Dependabot opens weekly PRs for GitHub Actions and Python packages.

1. Wait for CI to pass, then merge.
2. If CI fails, check out the PR branch and fix the cause:
   - **clang-format** update: run `just cpp-format` and commit.
   - **clang-tidy, ruff or mypy** update: fix the new findings.
   - **pybind11 or pybind11-stubgen** update: run `just py-stubs` and commit.
3. Keep `clang-format` and `clang-tidy` on the same major version (both are in
   `python/pyproject.toml`). If Dependabot bumps only one of them to a new major,
   bump the other in the same PR.

## C++ libraries

The C++ libraries are pinned to one vcpkg commit: `builtin-baseline` in
`cpp/vcpkg.json`.

1. Copy the SHA of a newer commit from
   [microsoft/vcpkg](https://github.com/microsoft/vcpkg/commits/master) into
   `builtin-baseline`.
2. Move your vcpkg to that commit (the script reads it from `cpp/vcpkg.json`),
   then reinstall:

   ```bash
   tools/install-vcpkg.sh "$VCPKG_ROOT"
   just install
   ```

3. Run `just cpp-test-release py-test-release cpp-test-asan cpp-test-tsan`.
4. Open a PR.

## Manual versions

Dependabot cannot update these. Bump them by hand.

| What | Where |
|------|-------|
| just | `rust-just==…` in `.github/actions/setup/action.yml` and `.github/workflows/docs.yml` |
| cibuildwheel (local) | `uvx cibuildwheel@…` in `justfile`: keep it equal to the version in `wheels.yml` |

## Python versions

**To add 3.N** (once numpy has wheels for it):

- `"cp3N-*"` in `[tool.cibuildwheel] build`, in `python/pyproject.toml`
- `"3.N"` in `matrix.python`, in `.github/workflows/ci.yml`

**To drop 3.M**, remove it from those two places, then raise the minimum in:

- `requires-python`, in `python/pyproject.toml`
- `target-version`, in `python/ruff.toml`
- `python_version`, in `python/mypy.ini`

Then run `cd python && uv lock`.

**The default Python** (3.13 now) is used for development, coverage and the
lint job. If you drop it, pick a new one and change it everywhere at once:

- `python/.python-version`
- `default:` of `python-version`, in `.github/actions/setup/action.yml`
- `matrix.python == '…'` in `COVERAGE`, in `.github/workflows/ci.yml`. If this
  matches no matrix entry, coverage silently stops running.

**Either way**, update the versions listed in `README.md` (Usage) and
`docs/tooling.md` (CI), and add a line to `CHANGELOG.md`.

## Releasing a version

1. Set the new version in `project(quant_finance VERSION x.y.z)` in
   `cpp/CMakeLists.txt`.
2. Run `just py-stubs`, because the stubs contain the version.
3. In `CHANGELOG.md`, rename `Unreleased` to `x.y.z - <date>` and start a new
   `Unreleased` section. For the first release, also delete the
   "Nothing has been released yet" note.

## One-time setup

- **GitHub → Settings → Rules → Rulesets → New ruleset → Import a ruleset:**
  import `.github/rulesets/main.json`. GitHub does not read the file by itself.
  It makes `main` accept changes only through pull requests, merged by squash
  or rebase, with no direct, force or deleting pushes and no bypass. After
  changing the file, delete the old ruleset on GitHub and import it again.
  It does not yet require CI to pass, so a pull request with failing checks
  can still be merged.
- **GitHub → Settings → Pages:** set **Source** to **GitHub Actions**, so the docs site can deploy.
- **GitHub → Settings → Security:** enable private vulnerability reporting.

## When CI fails without a code change

| Error | Fix |
|-------|-----|
| New compiler warnings | A runner image brought a newer compiler. Fix the warnings. |
| `py-stubs-check` fails | Run `just py-stubs` and commit. |
| `The lockfile at uv.lock needs to be updated` | Run `cd python && uv lock` and commit. |
| vcpkg download errors | Re-run the job. If it keeps failing, delete the cache under **Actions → Caches**. |
