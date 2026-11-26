"""Shared pytest fixtures."""

from collections.abc import Iterator

import pytest

from quant_finance.logger import Level, Logger


@pytest.fixture(autouse=True)
def reset_logger() -> Iterator[None]:
    """Restore the process-wide logger to its defaults around every test."""
    Logger.get().set_level(Level.OFF)
    Logger.get().forward_to_python_logging()
    yield
    Logger.get().set_level(Level.OFF)
    Logger.get().forward_to_python_logging()
