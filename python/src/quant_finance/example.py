"""Example matrix utilities for the quant_finance package.

Thin Python wrappers around the compiled C++ extension module
``quant_finance._core.example``.
"""

import numpy as np
import numpy.typing as npt

from quant_finance._core import example as _example


def scale_matrix(mat: npt.ArrayLike, scale: float) -> npt.NDArray[np.float64]:
    """Scale every element of a matrix by a scalar factor.

    *mat* may be any 2-D array-like convertible to ``float64`` (lists, integer
    arrays, C- or Fortran-ordered arrays). Inputs that are not Fortran-ordered
    ``float64`` are copied once during conversion. Non-finite values propagate
    according to IEEE 754 (e.g. ``nan * scale`` is ``nan``).

    :param mat: The 2-D input to scale.
    :param scale: The scalar value by which each element of *mat* is multiplied.
    :return: A new Fortran-ordered ``float64`` array whose elements equal those
        of *mat* multiplied by *scale*.
    :raises ValueError: If *mat* is not 2-D or cannot be converted to ``float64``.
    """
    arr = np.asarray(mat, dtype=np.float64)
    if arr.ndim != 2:
        raise ValueError(f"mat must be 2-D, got {arr.ndim}-D array with shape {arr.shape}")
    result: npt.NDArray[np.float64] = _example.scale_matrix(arr, scale)
    return result
