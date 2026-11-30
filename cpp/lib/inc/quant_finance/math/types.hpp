#pragma once

#include <Eigen/Dense>

/// @file types.hpp
/// @brief Common linear algebra type aliases used throughout the quant_finance library.

/// @brief Linear algebra types shared by the whole library.
///
/// Matrices are row-major, the same layout as a numpy array (C order), so they
/// cross between C++ and Python without being copied. Take inputs as the `_cref`
/// views below and return results by value.
namespace qf::math
{
    /// @brief A dynamic-size column vector of double-precision floating-point values.
    /// @ingroup qf_types
    using vector = Eigen::VectorXd;

    /// @brief A dynamic-size, row-major matrix of double-precision floating-point values.
    /// @ingroup qf_types
    using matrix = Eigen::Matrix<double, Eigen::Dynamic, Eigen::Dynamic, Eigen::RowMajor>;

    /// @brief Read-only view of a @ref vector, or of a contiguous 1-D numpy array, without copying.
    /// @ingroup qf_types
    using vector_cref = Eigen::Ref<const vector>;

    /// @brief Read-only view of a @ref matrix, or of a C-contiguous 2-D numpy array, without copying.
    /// @ingroup qf_types
    using matrix_cref = Eigen::Ref<const matrix>;
} // namespace qf::math
