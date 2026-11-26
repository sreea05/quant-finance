"""Unit tests for the quant_finance package."""

import numpy as np
import pytest

import quant_finance.example


def test_scale_matrix_basic() -> None:
    mat = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9]], dtype=float, order="F")
    expected = np.array([[5, 10, 15], [20, 25, 30], [35, 40, 45]], dtype=float, order="F")
    result = quant_finance.example.scale_matrix(mat, 5)
    np.testing.assert_array_almost_equal(result, expected)


def test_scale_matrix_by_zero() -> None:
    mat = np.array([[1, 2], [3, 4]], dtype=float, order="F")
    result = quant_finance.example.scale_matrix(mat, 0)
    np.testing.assert_array_almost_equal(result, np.zeros((2, 2)))


def test_scale_matrix_by_one() -> None:
    mat = np.array([[1.5, 2.5], [3.5, 4.5]], dtype=float, order="F")
    result = quant_finance.example.scale_matrix(mat, 1)
    np.testing.assert_array_almost_equal(result, mat)


def test_scale_matrix_accepts_c_order() -> None:
    mat = np.arange(6.0).reshape(2, 3)
    np.testing.assert_array_equal(quant_finance.example.scale_matrix(mat, 2), mat * 2)


def test_scale_matrix_accepts_int_array() -> None:
    mat = np.array([[1, 2], [3, 4]])
    result = quant_finance.example.scale_matrix(mat, 0.5)
    assert result.dtype == np.float64
    np.testing.assert_array_equal(result, mat * 0.5)


def test_scale_matrix_accepts_nested_lists() -> None:
    result = quant_finance.example.scale_matrix([[1.0, 2.0], [3.0, 4.0]], 2)
    np.testing.assert_array_equal(result, [[2.0, 4.0], [6.0, 8.0]])


def test_scale_matrix_does_not_modify_input() -> None:
    mat = np.array([[1.0, 2.0], [3.0, 4.0]], order="F")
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


@pytest.mark.parametrize("mat", [5.0, [1.0, 2.0, 3.0], np.zeros((2, 2, 2))])
def test_scale_matrix_rejects_non_2d(mat: object) -> None:
    with pytest.raises(ValueError, match="must be 2-D"):
        quant_finance.example.scale_matrix(mat, 2)  # type: ignore[arg-type]


def test_scale_matrix_rejects_non_numeric() -> None:
    with pytest.raises(ValueError, match="could not convert"):
        quant_finance.example.scale_matrix([["a", "b"]], 2)
