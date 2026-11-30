"""Unit tests for the quant_finance package."""

import numpy as np
import pytest

import quant_finance.example


def test_scale_matrix_basic() -> None:
    mat = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]], dtype=np.float64)
    expected = np.array([[5, 10, 15], [20, 25, 30], [35, 40, 45]], dtype=np.float64)
    result = quant_finance.example.scale_matrix(mat, 5)
    np.testing.assert_array_almost_equal(result, expected)


def test_scale_matrix_by_zero() -> None:
    mat = np.array([[1, 2], [3, 4]], dtype=np.float64)
    result = quant_finance.example.scale_matrix(mat, 0)
    np.testing.assert_array_almost_equal(result, np.zeros((2, 2)))


def test_scale_matrix_by_one() -> None:
    mat = np.array([[1.5, 2.5], [3.5, 4.5]])
    result = quant_finance.example.scale_matrix(mat, 1)
    np.testing.assert_array_almost_equal(result, mat)


def test_scale_matrix_does_not_modify_input() -> None:
    mat = np.array([[1.0, 2.0], [3.0, 4.0]])
    original = mat.copy()
    quant_finance.example.scale_matrix(mat, 3)
    np.testing.assert_array_equal(mat, original)


@pytest.mark.parametrize("shape", [(0, 0), (0, 3), (3, 0)])
def test_scale_matrix_empty(shape: tuple[int, int]) -> None:
    assert quant_finance.example.scale_matrix(np.zeros(shape), 2).shape == shape


def test_scale_matrix_propagates_non_finite() -> None:
    mat = np.array([[np.nan, np.inf], [-np.inf, 1.0]])
    result = quant_finance.example.scale_matrix(mat, 2)
    np.testing.assert_array_equal(result, [[np.nan, np.inf], [-np.inf, 2.0]])


@pytest.mark.parametrize("mat", [np.float64(5.0), np.zeros(3), np.zeros((2, 2, 2))])
def test_scale_matrix_rejects_non_2d(mat: np.ndarray) -> None:
    with pytest.raises(ValueError, match="must be 2-D"):
        quant_finance.example.scale_matrix(mat, 2)


# ── Zero copy: Python → C++ ──────────────────────────────────────────────────
# The binding refuses any input it could only pass by copying, so an accepted
# array is always read in place.


def test_scale_matrix_accepts_contiguous_views_without_copying() -> None:
    big = np.arange(12.0).reshape(4, 3)
    rows = big[1:3]  # a view into big, still C-contiguous
    assert np.shares_memory(rows, big)
    np.testing.assert_array_equal(quant_finance.example.scale_matrix(rows, 2), rows * 2)


def test_scale_matrix_accepts_read_only_arrays() -> None:
    mat = np.ones((2, 2))
    mat.flags.writeable = False
    np.testing.assert_array_equal(quant_finance.example.scale_matrix(mat, 2), mat * 2)


@pytest.mark.parametrize(
    "mat",
    [
        pytest.param(np.ones((2, 3), order="F"), id="fortran-order"),
        pytest.param(np.ones((3, 4))[:, 1:3], id="non-contiguous-slice"),
        pytest.param(np.ones((3, 2)).T, id="transpose"),
        pytest.param(np.ones((2, 2), dtype=np.int64), id="int64"),
        pytest.param(np.ones((2, 2), dtype=np.float32), id="float32"),
        pytest.param([[1.0, 2.0], [3.0, 4.0]], id="list"),
    ],
)
def test_scale_matrix_rejects_input_that_would_need_a_copy(mat: object) -> None:
    with pytest.raises(TypeError, match="incompatible function arguments"):
        quant_finance.example.scale_matrix(mat, 2)  # type: ignore[arg-type]


# ── Zero copy: C++ → Python ──────────────────────────────────────────────────


def test_scale_matrix_result_uses_the_cpp_buffer() -> None:
    result = quant_finance.example.scale_matrix(np.ones((2, 3)), 2)
    # numpy did not allocate this memory: it belongs to the C++ matrix, which
    # result.base keeps alive.
    assert not result.flags.owndata
    assert result.base is not None
    assert result.dtype == np.float64
    assert result.flags.c_contiguous
    assert result.flags.writeable


def test_scale_matrix_result_outlives_the_call() -> None:
    result = quant_finance.example.scale_matrix(np.full((50, 50), 3.0), 2)
    np.testing.assert_array_equal(result, np.full((50, 50), 6.0))
