# Maintenance guide

Routine work that keeps the build, CI and release tooling healthy. What exists
is described in [infrastructure.md](infrastructure.md).

## Schedule

| When | Task | Section |
|------|------|---------|
| Weekly | Review and merge Dependabot pull requests | [Dependabot PRs](#review-dependabot-prs) |
| Every release | Cut a release | [Releasing](#cut-a-release) |
| After changing bindings | Regenerate type stubs | [Stubs](#regenerate-type-stubs) |
| Monthly or quarterly | Bump the vcpkg baseline | [vcpkg](#bump-the-vcpkg-baseline) |
| Monthly or quarterly | Bump tools Dependabot cannot see | [Manual pins](#bump-manual-pins) |
| Each October (new CPython) | Add the new Python version | [Python versions](#add-or-drop-a-python-version) |
| When a CPython version reaches end of life | Drop it | [Python versions](#add-or-drop-a-python-version) |
| When GitHub retires a runner image | Update runner labels | [Runner images](#runner-images) |
| When a vulnerability is reported | Triage and fix | [Security reports](#handle-a-security-report) |
| When CI breaks without a code change | Diagnose | [Troubleshooting](#troubleshooting-ci) |

Rule for every upgrade: only adopt releases that are **at least two weeks old**.
Dependabot enforces this with its 14-day cooldown. Apply the same rule to
manual bumps.

## Review Dependabot PRs

Dependabot opens grouped weekly PRs for:

- **GitHub Actions** (`.github/workflows/*`, `.github/actions/setup`). It
  updates both the SHA and the `# vX.Y.Z` comment.
- **Python packages** (`python/pyproject.toml` + `uv.lock`). Dev tools and
  runtime dependencies come in separate groups.

For each PR:

1. Wait for all three workflows (CI, Wheels, Docs) to pass.
2. Pay extra attention to these updates:
   - **clang-format.** A new version may reformat code. Check out the branch,
     run `just cpp-format`, and commit the result to the PR. Keep
     `clang-format` and `clang-tidy` on the same major version.
   - **clang-tidy.** New checks may fire. Fix the findings, or disable a check
     in `cpp/.clang-tidy` with a comment explaining why.
   - **ruff or mypy.** New rules or stricter inference. Fix them in the PR.
   - **pybind11 or pybind11-stubgen.** Stub output may change. Run
     `just py-stubs` and commit.
   - **cibuildwheel action.** Also update the version in the justfile's
     `py-build-wheels` recipe (see [Manual pins](#bump-manual-pins)).
3. Merge.

## Cut a release

1. Make sure `main` is green.
2. Bump `project(quant_finance VERSION x.y.z)` in `cpp/CMakeLists.txt`,
   following the [versioning policy](../CONTRIBUTING.md#versioning-and-deprecation-policy).
3. Run `just py-stubs`. The stubs record `__version__`, and `py-stubs-check`
   fails until they are regenerated.
4. In `CHANGELOG.md`, move the `Unreleased` entries under
   `## [x.y.z] - YYYY-MM-DD`, and leave an empty `Unreleased` section.
5. Commit ("Release x.y.z"), open a PR, and merge it.
6. Tag the merge commit and push the tag:

   ```bash
   git switch main && git pull
   git tag vx.y.z
   git push origin vx.y.z
   ```

7. The `Wheels` workflow checks the tag matches the CMake version, builds all
   wheels, publishes them to PyPI, and creates the GitHub release.
8. Check the release on PyPI with `pip install quant-finance==x.y.z` in a clean
   environment.

**If the release job fails after publishing to PyPI:** PyPI does not allow
re-uploading a version. Fix the problem, bump to the next patch version, and
release again.

### One-time setup (before the first release)

- **PyPI:** add a [trusted publisher](https://docs.pypi.org/trusted-publishers/)
  for this repository, with workflow `wheels.yml` and environment `pypi`.
- **GitHub → Settings → Environments:** create `pypi`. Adding required
  reviewers makes releases need manual approval.
- **GitHub → Settings → Pages:** set Source to **GitHub Actions**.
- **GitHub → Settings → Code security:** enable private vulnerability
  reporting and Dependabot alerts.
- **GitHub → Settings → Branches:** protect `main` and require the CI, Wheels
  and Docs checks to pass.

## Regenerate type stubs

Run this whenever anything in `cpp/bindings/` changes, and after a version bump:

```bash
just py-stubs        # rebuilds the extension and rewrites python/src/quant_finance/_core/*.pyi
git add python/src/quant_finance/_core
```

CI's `py-stubs-check` fails if the committed stubs differ from what the current
build generates.

## Bump the vcpkg baseline

Dependabot does not support vcpkg. To update the C++ libraries:

1. Pick a [microsoft/vcpkg](https://github.com/microsoft/vcpkg/commits/master)
   commit that is at least two weeks old.
2. Put its full SHA in `builtin-baseline` in `cpp/vcpkg.json`. Nothing else
   references it: `tools/install-vcpkg.sh` reads it, and the CI cache key
   includes the file's hash.
3. Update your local vcpkg checkout and reinstall:

   ```bash
   git -C "$VCPKG_ROOT" fetch && git -C "$VCPKG_ROOT" checkout <sha>
   just install
   ```

4. Run the full suite, sanitizers and the installed-package check:
   `just cpp-test-release cpp-test-coverage py-test-coverage cpp-test-asan cpp-test-tsan cpp-test-install`.
5. Note the new library versions under `Changed` in `CHANGELOG.md`. To see
   them, run `ls cpp/vcpkg_installed/vcpkg/info/`.

## Bump manual pins

These versions are pinned in places Dependabot does not update:

| What | Where | Keep in sync with |
|------|-------|-------------------|
| just | `rust-just==…` in `.github/actions/setup/action.yml` and `.github/workflows/docs.yml` | Each other, and roughly your local `just --version` |
| cibuildwheel (local) | `uvx cibuildwheel@…` in the `py-build-wheels` recipe in `justfile` | The `pypa/cibuildwheel` action version in `wheels.yml` |
| manylinux image | `manylinux-*-image` in `[tool.cibuildwheel.linux]` (`python/pyproject.toml`) | The glibc floor in the README's supported-platforms table |
| macOS deployment target | `MACOSX_DEPLOYMENT_TARGET` in `[tool.cibuildwheel.macos]` | README supported-platforms table |
| Build backend minimums | `[build-system] requires` (`scikit-build-core>=…`, `pybind11>=…`) | Raise them only when you depend on a newer feature |
| numpy minimum | `dependencies` in `python/pyproject.toml` | The lowest numpy you test against |

## Add or drop a Python version

CPython releases a new version every October, and each version is supported
for five years.

**To add `3.N`** (once numpy publishes wheels for it):

1. Update `python/pyproject.toml`:
   - add `"cp3N-*"` to `[tool.cibuildwheel] build`;
   - check `requires-python` still allows it.
2. In `.github/workflows/ci.yml`, add `"3.N"` to `matrix.python`. Optionally
   move the coverage combination (`matrix.python == '3.13'`) to a newer
   version.
3. Update the Python versions in the README's supported-platforms table, and
   add a `CHANGELOG.md` entry.

**To drop `3.M`** (at its end of life, or when a dependency drops it):

1. Remove `"cp3M-*"` from `[tool.cibuildwheel] build`, and `"3.M"` from
   `matrix.python` in `ci.yml`.
2. Raise `requires-python`, ruff's `target-version` (`python/ruff.toml`) and
   mypy's `python_version` (`python/mypy.ini`) to the new minimum. Then run
   `just py-lint-fix` to adopt newer syntax.
3. Run `cd python && uv lock`, and commit the lockfile.
4. Update the README and `CHANGELOG.md` (dropping a version is a notable
   change).

## Runner images

`wheels.yml` names specific runners: `ubuntu-latest`, `ubuntu-24.04-arm`,
`macos-15`, `macos-15-intel` and `windows-latest`. GitHub announces
deprecations on its [changelog](https://github.blog/changelog/). In
particular, Intel macOS runners are being phased out. When `macos-15-intel`
goes away, either cross-compile x86_64 wheels on an arm64 runner (set
`archs = ["x86_64"]` for macOS and use vcpkg triplet `x64-osx`) or stop
shipping Intel macOS wheels, and update the README.

`*-latest` labels move to new OS versions automatically. That can bring a new
compiler. See [troubleshooting](#troubleshooting-ci).

## Handle a security report

Reports arrive privately through GitHub's private vulnerability reporting (see
[SECURITY.md](../SECURITY.md)).

1. Acknowledge the report within 7 days.
2. Reproduce it, and develop the fix in a private fork from the advisory
   (**Security → Advisories → the advisory → Start a temporary private fork**).
3. Release a patch version (see [Releasing](#cut-a-release)), then publish
   the advisory, crediting the reporter.

## Troubleshooting CI

| Symptom | Likely cause | Fix |
|---------|-------------|-----|
| New compiler warnings fail the build, with no code change | A runner image update brought a newer GCC or Clang | Fix the warnings. If a warning is a false positive, adjust `cpp/cmake/CompilerWarnings.cmake` with a comment. |
| `ThreadSanitizer: unexpected memory mapping` | The kernel's ASLR entropy is too high for TSan | Already worked around with `vm.mmap_rnd_bits=28` in `ci.yml`. If it comes back, lower that value. |
| vcpkg download or build failures | Upstream mirror outage, or a stale binary cache | Re-run the job. If the cache is suspect, change `cache-key` in the job or delete the cache under **Actions → Caches**. |
| `py-stubs-check` fails | Bindings changed or the version was bumped without `just py-stubs` | Run `just py-stubs` and commit. |
| `uv lock --check` fails | `pyproject.toml` was edited without relocking | Run `cd python && uv lock` and commit. |
| Coverage below 100% | New code without tests, or a new compiler emitting extra branches | Add tests. Only exclude genuinely unreachable code, with a `GCOVR_EXCL_*` comment explaining why. |
| Release job: "Tag … does not match project version" | The tag and `project(VERSION)` differ | Delete the tag (`git push --delete origin vX`), fix the version, then tag again. |
| Pages deploy fails | Pages is not enabled for GitHub Actions | See the [one-time setup](#one-time-setup-before-the-first-release). |

## Housekeeping

- `just clean` removes everything ignored by git: build trees, the venv,
  coverage and docs output. Run `just install` afterwards.
- After big CMake changes, if a preset behaves oddly, delete its build
  directory (`rm -rf cpp/build/<preset>`).
- The gcovr exclusions in `cpp/gcovr/gcovr.cfg` and the disabled checks in
  `cpp/.clang-tidy` should stay short. When you revisit them, remove any
  entry that is no longer needed.
