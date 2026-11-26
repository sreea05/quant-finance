"""
Compiled C++ core of the quant_finance package.
"""

from __future__ import annotations
from . import logger
from . import example

__all__: list[str] = ["example", "logger"]
__version__: str = "0.1.0"
