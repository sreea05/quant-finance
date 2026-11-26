#include <string>

#include <gtest/gtest.h>

#include "quant_finance/version.hpp"

TEST(version, string_matches_components)
{
    const std::string expected = std::to_string(qf::version_major) + "." + std::to_string(qf::version_minor) + "." +
                                 std::to_string(qf::version_patch);
    EXPECT_EQ(qf::version, expected);
}
