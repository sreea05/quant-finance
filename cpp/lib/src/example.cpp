#include "quant_finance/example.hpp"

namespace qf::example
{
    qf::math::matrix scale_matrix(const Eigen::Ref<const qf::math::matrix>& mat, const double scale)
    {
        qf::math::matrix result = mat * scale;
        return result;
    }
} // namespace qf::example
