"""
Example module
"""

from __future__ import annotations
import numpy
import numpy.typing
import typing

__all__: list[str] = ["scale_matrix"]

def scale_matrix(
    mat: typing.Annotated[numpy.typing.NDArray[numpy.float64], "[m, n]", "flags.c_contiguous"],
    scale: typing.SupportsFloat | typing.SupportsIndex,
) -> typing.Annotated[numpy.typing.NDArray[numpy.float64], "[m, n]"]: ...
