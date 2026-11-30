#pragma once

#include <Eigen/Dense>

#include "quant_finance/math/types.hpp"

/**
 * @brief Example arithmetic operations on @ref qf::math::matrix types.
 *
 * Demonstrates basic double-precision matrix operations using the type aliases
 * defined in @ref qf::math.
 */
namespace qf::example
{
    /**
     * @brief Scales every element of a matrix by a scalar factor.
     * @ingroup qf_functions
     *
     * @param mat   The matrix to scale, as a read-only view (not copied).
     * @param scale The scalar value by which each element of @p mat is multiplied.
     * @return      A new @ref qf::math::matrix whose elements equal those of @p mat
     *              multiplied by @p scale.
     */
    qf::math::matrix scale_matrix(const qf::math::matrix_cref& mat, double scale);
} // namespace qf::example
