"""Control and route log output from the C++ library.

By default, messages emitted by the C++ library are forwarded to the standard
:mod:`logging` logger named ``"quant_finance"``, so they are handled by the
application's logging configuration. The C++ :class:`Level` still decides which
messages are emitted at all (``OFF`` by default)::

    import logging
    from quant_finance.logger import Level, Logger

    logging.basicConfig(level=logging.DEBUG)
    Logger.get().set_level(Level.DEBUG)

C++ levels map to :mod:`logging` levels as follows: ``TRACE`` -> 5,
``DEBUG`` -> ``DEBUG``, ``INFO`` -> ``INFO``, ``WARN`` -> ``WARNING``,
``ERR`` -> ``ERROR``, ``CRITICAL`` -> ``CRITICAL``.
"""

from __future__ import annotations

import enum
import logging

from quant_finance._core import logger as _logger


class Level(enum.IntEnum):
    """Severity levels for the :class:`Logger`.

    The numeric values mirror the C++ levels so that integer comparisons
    between the Python and C++ representations are valid.
    """

    TRACE = 0
    """Fine-grained diagnostic messages."""
    DEBUG = 1
    """Coarse-grained diagnostic messages."""
    INFO = 2
    """Informational runtime messages."""
    WARN = 3
    """Potentially harmful situations."""
    ERR = 4
    """Error events that may still allow continued execution."""
    CRITICAL = 5
    """Severe errors that will likely abort the program."""
    OFF = 6
    """Disables all logging output."""


PYTHON_LOGGER_NAME = "quant_finance"
"""Name of the :mod:`logging` logger that receives C++ log messages."""

TRACE = 5
"""Python :mod:`logging` level used for C++ ``TRACE`` messages."""

_TO_PYTHON_LEVEL = {
    Level.TRACE: TRACE,
    Level.DEBUG: logging.DEBUG,
    Level.INFO: logging.INFO,
    Level.WARN: logging.WARNING,
    Level.ERR: logging.ERROR,
    Level.CRITICAL: logging.CRITICAL,
}

# Library convention: let the application decide where messages go.
logging.getLogger(PYTHON_LOGGER_NAME).addHandler(logging.NullHandler())


def _forward_to_python_logging(level: _logger.level, message: str) -> None:
    """Callback invoked by the C++ logger for each emitted message."""
    logging.getLogger(PYTHON_LOGGER_NAME).log(_TO_PYTHON_LEVEL[Level(int(level))], message)


class Logger:
    """Thread-safe singleton logger used to control the log level of the
    C++ library.

    Wraps the C++ ``qf::logger`` singleton and exposes an interface for
    querying and setting the minimum severity level.  Messages below the
    active level are silently discarded by the C++ layer.  Only one instance
    exists per process; obtain it via :meth:`Logger.get`.

    Calling ``Logger()`` directly raises :class:`TypeError`.

    Example::

        Logger.get().set_level(Level.INFO)
    """

    _instance: Logger | None = None
    _token = object()

    def __init__(self, _token: object = None) -> None:
        if _token is not Logger._token:
            raise TypeError("Logger is a singleton; use Logger.get() instead")
        self._logger = _logger.logger.get()

    @classmethod
    def get(cls) -> Logger:
        """Return the process-wide :class:`Logger` singleton.

        The instance is created on the first call and reused on every
        subsequent call.

        :returns: The singleton :class:`Logger` instance.
        :rtype: Logger
        """
        if cls._instance is None:
            cls._instance = cls(Logger._token)
        return cls._instance

    def set_level(self, level: Level) -> None:
        """Set the minimum severity level for emitted messages.

        Messages below *level* are silently discarded.

        :param level: The desired minimum :class:`Level`.
        :type level: Level
        """
        self._logger.set_level(Logger._to_cpp_level(level))

    def get_level(self) -> Level:
        """Return the currently active severity level.

        :returns: The current :class:`Level`.
        :rtype: Level
        """
        return Level(int(self._logger.get_level()))

    def forward_to_python_logging(self, enabled: bool = True) -> None:
        """Choose where C++ log messages are written.

        :param enabled: ``True`` (the default on import) forwards messages to the
            :mod:`logging` logger named :data:`PYTHON_LOGGER_NAME`; ``False``
            makes the C++ library write formatted messages to stderr instead.
        :type enabled: bool
        """
        self._logger.set_callback(_forward_to_python_logging if enabled else None)

    def trace(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.TRACE`.

        Like every C++ message, it is dropped if below the active level, and
        otherwise forwarded to :mod:`logging` (or written to stderr, see
        :meth:`forward_to_python_logging`).

        :param message: The message text.
        """
        self._logger.trace(message)

    def debug(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.DEBUG`.

        :param message: The message text.
        """
        self._logger.debug(message)

    def info(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.INFO`.

        :param message: The message text.
        """
        self._logger.info(message)

    def warn(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.WARN`.

        :param message: The message text.
        """
        self._logger.warn(message)

    def error(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.ERR`.

        :param message: The message text.
        """
        self._logger.error(message)

    def critical(self, message: str) -> None:
        """Emit *message* through the C++ logger at :attr:`Level.CRITICAL`.

        :param message: The message text.
        """
        self._logger.critical(message)

    def flush(self) -> None:
        """Flush C++ log output written to stderr.

        Only needed when forwarding to :mod:`logging` is off; forwarded
        messages are not buffered by the C++ logger.
        """
        self._logger.flush()

    @staticmethod
    def _to_cpp_level(level: Level) -> _logger.level:
        """Convert a Python :class:`Level` to the underlying C++ ``level`` enum."""
        return _logger.level(int(level))


Logger.get().forward_to_python_logging()
