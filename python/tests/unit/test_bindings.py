"""Checks that every name bound in quant_finance._core has a Python wrapper.

Python code reaches the compiled bindings only through the wrapper modules in
quant_finance (ruff bans importing quant_finance._core anywhere else). This
file is the one exception: it inspects the bindings, but never calls them.
"""

import ast
import types
from pathlib import Path

import pytest

import quant_finance
from quant_finance import _core  # noqa: TID251 - inspects the bindings only
from quant_finance.logger import Level

PACKAGE_DIR = Path(quant_finance.__file__).parent


def _bound_names(module: types.ModuleType) -> set[str]:
    """Public names a binding submodule exposes: functions, classes, enums and
    the public methods of classes (enum members are values, not bindings)."""
    names = set()
    for name, obj in vars(module).items():
        if name.startswith("_"):
            continue
        names.add(name)
        if isinstance(obj, type) and not hasattr(obj, "__members__"):
            names.update(attr for attr in vars(obj) if not attr.startswith("_"))
    return names


def _names_used_in(path: Path) -> set[str]:
    """Attribute and imported names that appear in a wrapper module."""
    tree = ast.parse(path.read_text())
    used = {node.attr for node in ast.walk(tree) if isinstance(node, ast.Attribute)}
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom):
            used.update(alias.name for alias in node.names)
    return used


_SUBMODULES = sorted(name for name, obj in vars(_core).items() if isinstance(obj, types.ModuleType))


@pytest.mark.parametrize("submodule", _SUBMODULES)
def test_every_binding_is_used_by_its_wrapper(submodule: str) -> None:
    wrapper = PACKAGE_DIR / f"{submodule}.py"
    assert wrapper.is_file(), f"_core.{submodule} has no wrapper module {wrapper.name}"
    unwrapped = _bound_names(getattr(_core, submodule)) - _names_used_in(wrapper)
    assert not unwrapped, (
        f"bound in _core.{submodule} but not used by {wrapper.name}: {sorted(unwrapped)}"
    )


def test_top_level_bindings_are_used_by_the_package() -> None:
    top_level = {"__version__"} | {
        name
        for name, obj in vars(_core).items()
        if not name.startswith("_") and not isinstance(obj, types.ModuleType)
    }
    unwrapped = top_level - _names_used_in(PACKAGE_DIR / "__init__.py")
    assert not unwrapped, f"bound in _core but not used by __init__.py: {sorted(unwrapped)}"


def test_level_mirrors_the_cpp_enum() -> None:
    cpp_levels = {name: int(value) for name, value in _core.logger.level.__members__.items()}
    assert {level.name: level.value for level in Level} == cpp_levels
