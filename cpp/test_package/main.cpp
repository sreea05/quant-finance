#include <iostream>

#include <quant_finance/example.hpp>
#include <quant_finance/logger.hpp>
#include <quant_finance/version.hpp>

int main()
{
    qf::logger::get().set_level(qf::logger::level::INFO);
    qf::logger::get().info("test_package linked against quant_finance");

    const qf::math::matrix result = qf::example::scale_matrix(qf::math::matrix::Identity(2, 2), 3.0);
    std::cout << "quant_finance " << qf::version << ": trace = " << result.trace() << '\n';
    return result.trace() == 6.0 ? 0 : 1;
}
