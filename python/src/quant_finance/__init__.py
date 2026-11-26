"""Quantitative finance library backed by a C++ core.

Importing the package also imports :mod:`quant_finance.logger`, which routes
C++ log messages to the standard :mod:`logging` module.
"""

from quant_finance import example, logger
from quant_finance._core import __version__

__all__ = ["__version__", "example", "logger"]
