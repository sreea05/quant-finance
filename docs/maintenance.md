# Maintenance

The routine tasks that keep this repository healthy.

## Routine tasks

| Task | When | How |
|------|------|-----|
| Merge dependency updates | Weekly, when Dependabot opens PRs | [Dependency updates](#dependency-updates) |
| Update the C++ libraries | Every few months | [C++ libraries](#c-libraries) |
| Update tools Dependabot can't | Every few months | [Manual versions](#manual-versions) |
| Add a new Python version | Each October, when CPython releases one | [Python versions](#python-versions) |
| Drop an old Python version | When it reaches end of life | [Python versions](#python-versions) |
| Release | When you want to publish | [Release](#release) |

Only adopt new versions that are **at least two weeks old**. Dependabot already
waits 14 days.

## Dependency updates

Dependabot opens weekly PRs for GitHub Actions and Python packages.

1. Wait for CI to pass, then merge.
2. If CI fails, check out the PR branch and fix the cause:
   - **clang-format** update: run `just cpp-format` and commit.
   - **clang-tidy, ruff or mypy** update: fix the new findings.
   - **pybind11 or pybind11-stubgen** update: run `just py-stubs` and commit.

## C++ libraries

The C++ libraries are pinned to one vcpkg commit: `builtin-baseline` in
`cpp/vcpkg.json`.

1. Copy the SHA of a newer commit from
   [microsoft/vcpkg](https://github.com/microsoft/vcpkg/commits/master) into
   `builtin-baseline`.
2. Update your local vcpkg checkout to that commit, then reinstall:

   ```bash
   git -C "$VCPKG_ROOT" fetch && git -C "$VCPKG_ROOT" checkout <sha>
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

**To add 3.N** (once numpy has wheels for it), add it in two places:

- `"cp3N-*"` in `[tool.cibuildwheel] build`, in `python/pyproject.toml`
- `"3.N"` in `matrix.python`, in `.github/workflows/ci.yml`

**To drop 3.M**, remove it from those two places, then raise the minimum in:

- `requires-python`, in `python/pyproject.toml`
- `target-version`, in `python/ruff.toml`
- `python_version`, in `python/mypy.ini`

Then run `cd python && uv lock`.

Either way, update the supported versions in `README.md` and add a line to
`CHANGELOG.md`.

## Release

1. Set the new version in `project(quant_finance VERSION x.y.z)` in
   `cpp/CMakeLists.txt`.
2. Run `just py-stubs`; the stubs contain the version.
3. In `CHANGELOG.md`, rename `Unreleased` to `x.y.z - <date>`.
4. Merge these changes to `main`.
5. Tag and push:

   ```bash
   git tag vx.y.z
   git push origin vx.y.z
   ```

CI then builds the wheels, publishes them to PyPI and creates the GitHub
release.

### One-time setup (before the first release)

- **PyPI:** add a [trusted publisher](https://docs.pypi.org/trusted-publishers/):
  this repository, workflow `wheels.yml`, environment `pypi`.
- **GitHub → Settings → Environments:** create `pypi`.
- **GitHub → Settings → Pages:** set **Source** to **GitHub Actions**.
- **GitHub → Settings → Security:** enable private vulnerability reporting.

## When CI fails without a code change

| Error | Fix |
|-------|-----|
| New compiler warnings | A runner image brought a newer compiler. Fix the warnings. |
| `py-stubs-check` fails | Run `just py-stubs` and commit. |
| `uv lock --check` fails | Run `cd python && uv lock` and commit. |
| vcpkg download errors | Re-run the job. If it keeps failing, delete the cache under **Actions → Caches**. |
| Release: tag does not match version | Delete the tag, fix the version in `cpp/CMakeLists.txt`, tag again. |
