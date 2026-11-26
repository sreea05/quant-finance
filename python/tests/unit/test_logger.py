"""Unit tests for quant_finance.logger."""

import logging
import threading

import pytest

from quant_finance._core import logger as _core_logger
from quant_finance.logger import PYTHON_LOGGER_NAME, TRACE, Level, Logger


def test_get_returns_same_instance() -> None:
    assert Logger.get() is Logger.get()


def test_get_level_returns_level_enum() -> None:
    assert isinstance(Logger.get().get_level(), Level)


@pytest.mark.parametrize("level", list(Level))
def test_set_and_get_level_roundtrip(level: Level) -> None:
    Logger.get().set_level(level)
    assert Logger.get().get_level() == level


@pytest.mark.parametrize("value", [-1, 7, 99])
def test_set_level_rejects_invalid_value(value: int) -> None:
    Logger.get().set_level(Level.WARN)
    with pytest.raises(ValueError, match="Invalid log level"):
        Logger.get().set_level(value)  # type: ignore[arg-type]
    assert Logger.get().get_level() == Level.WARN
    Logger.get().set_level(Level.OFF)


@pytest.mark.parametrize("level", list(Level))
def test_cpp_level_integer_matches(level: Level) -> None:
    assert int(Logger._to_cpp_level(level)) == int(level)


_CPP = _core_logger.logger.get()


@pytest.mark.parametrize(
    ("method", "python_level"),
    [
        ("trace", TRACE),
        ("debug", logging.DEBUG),
        ("info", logging.INFO),
        ("warn", logging.WARNING),
        ("error", logging.ERROR),
        ("critical", logging.CRITICAL),
    ],
)
def test_cpp_messages_reach_python_logging(
    caplog: pytest.LogCaptureFixture, method: str, python_level: int
) -> None:
    Logger.get().set_level(Level.TRACE)
    with caplog.at_level(TRACE, logger=PYTHON_LOGGER_NAME):
        getattr(_CPP, method)(f"{method} message")
    assert [(r.name, r.levelno, r.getMessage()) for r in caplog.records] == [
        (PYTHON_LOGGER_NAME, python_level, f"{method} message")
    ]
    Logger.get().set_level(Level.OFF)


def test_cpp_level_filters_before_python_logging(caplog: pytest.LogCaptureFixture) -> None:
    Logger.get().set_level(Level.WARN)
    with caplog.at_level(TRACE, logger=PYTHON_LOGGER_NAME):
        _CPP.info("hidden")
        _CPP.warn("shown")
    assert [r.getMessage() for r in caplog.records] == ["shown"]
    Logger.get().set_level(Level.OFF)


def test_forwarding_can_be_disabled(
    caplog: pytest.LogCaptureFixture, capfd: pytest.CaptureFixture[str]
) -> None:
    Logger.get().set_level(Level.INFO)
    Logger.get().forward_to_python_logging(False)
    with caplog.at_level(TRACE, logger=PYTHON_LOGGER_NAME):
        _CPP.info("to stderr")
        _CPP.flush()
    Logger.get().forward_to_python_logging()
    Logger.get().set_level(Level.OFF)
    assert caplog.records == []
    assert "[quant_finance] [info] to stderr" in capfd.readouterr().err


def test_forwarding_from_other_threads(caplog: pytest.LogCaptureFixture) -> None:
    Logger.get().set_level(Level.INFO)
    with caplog.at_level(logging.INFO, logger=PYTHON_LOGGER_NAME):
        threads = [
            threading.Thread(target=lambda: [_CPP.info("x") for _ in range(100)]) for _ in range(4)
        ]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
    Logger.get().set_level(Level.OFF)
    assert len(caplog.records) == 400
