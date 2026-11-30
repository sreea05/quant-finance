"""Example matrix utilities for the quant_finance package.

Thin Python wrappers around the compiled C++ extension module
``quant_finance._core.example``.
"""

import numpy as np
import numpy.typing as npt

from quant_finance._core import example as _example


def scale_matrix(mat: npt.NDArray[np.float64], scale: float) -> npt.NDArray[np.float64]:
    """Scale every element of a matrix by a scalar factor.

    Neither the input nor the result is copied between Python and C++: C++
    reads *mat* in place, and the result is the matrix C++ created. Non-finite
    values propagate according to IEEE 754 (e.g. ``nan * scale`` is ``nan``).

    :param mat: A 2-D, C-contiguous ``float64`` numpy array, such as one made
        by ``np.array(..., dtype=np.float64)``. Lists, other dtypes,
        Fortran-ordered arrays and non-contiguous slices are rejected rather
        than copied; convert them first, for example with
        ``np.ascontiguousarray(mat, dtype=np.float64)``.
    :param scale: The scalar value by which each element of *mat* is multiplied.
    :return: A new C-contiguous ``float64`` array whose elements equal those of
        *mat* multiplied by *scale*.
    :raises ValueError: If *mat* is not 2-D.
    :raises TypeError: If *mat* is not a C-contiguous ``float64`` numpy array.
    """
    if np.ndim(mat) != 2:
        raise ValueError(f"mat must be 2-D, got {np.ndim(mat)}-D input")
    result: npt.NDArray[np.float64] = _example.scale_matrix(mat, scale)
    return result
