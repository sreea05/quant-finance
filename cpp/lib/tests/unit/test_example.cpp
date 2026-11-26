#include <cmath>
#include <limits>

#include <gtest/gtest.h>

#include "quant_finance/example.hpp"
#include "quant_finance/math/types.hpp"

TEST(example, scale_matrix)
{
    qf::math::matrix mat(3, 3);
    // clang-format off
        mat <<  1, 2, 3,
                4, 5, 6,
                7, 8, 9;
    // clang-format on

    qf::math::matrix expected(3, 3);
    // clang-format off
        expected << 5,  10, 15,
                    20, 25, 30,
                    35, 40, 45;
    // clang-format on

    const qf::math::matrix result = qf::example::scale_matrix(mat, 5);
    EXPECT_TRUE(result.isApprox(expected));
}

TEST(example, scale_matrix_by_zero)
{
    qf::math::matrix mat(2, 2);
    // clang-format off
    mat << 1, 2,
           3, 4;
    // clang-format on

    const qf::math::matrix result = qf::example::scale_matrix(mat, 0);
    EXPECT_TRUE(result.isZero());
}

TEST(example, scale_matrix_by_one)
{
    qf::math::matrix mat(2, 2);
    // clang-format off
    mat << 1.5, 2.5,
           3.5, 4.5;
    // clang-format on

    const qf::math::matrix result = qf::example::scale_matrix(mat, 1);
    EXPECT_TRUE(result.isApprox(mat));
}

TEST(example, scale_matrix_empty)
{
    const qf::math::matrix empty(0, 3);
    const qf::math::matrix result = qf::example::scale_matrix(empty, 2);
    EXPECT_EQ(result.rows(), 0);
    EXPECT_EQ(result.cols(), 3);
}

TEST(example, scale_matrix_propagates_non_finite)
{
    qf::math::matrix mat(1, 3);
    mat << std::numeric_limits<double>::quiet_NaN(), std::numeric_limits<double>::infinity(), 1.0;
    const qf::math::matrix result = qf::example::scale_matrix(mat, 2);
    EXPECT_TRUE(std::isnan(result(0, 0)));
    EXPECT_EQ(result(0, 1), std::numeric_limits<double>::infinity());
    EXPECT_EQ(result(0, 2), 2.0);
}

TEST(example, scale_matrix_accepts_block_view)
{
    qf::math::matrix mat(3, 3);
    // clang-format off
    mat << 1, 2, 3,
           4, 5, 6,
           7, 8, 9;
    // clang-format on
    qf::math::matrix expected(2, 2);
    // clang-format off
    expected << 10, 12,
                16, 18;
    // clang-format on
    const qf::math::matrix result = qf::example::scale_matrix(mat.bottomRightCorner(2, 2), 2);
    EXPECT_TRUE(result.isApprox(expected));
}
