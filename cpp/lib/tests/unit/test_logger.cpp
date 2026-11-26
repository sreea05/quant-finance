#include <array>
#include <atomic>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#include <gtest/gtest.h>

#include "quant_finance/logger.hpp"

using qf::logger;

namespace
{
    /// Restores the logger singleton to its default state around every test.
    class logger_test : public testing::Test
    {
      protected:
        void SetUp() override
        {
            reset();
        }

        void TearDown() override
        {
            reset();
        }

      private:
        static void reset()
        {
            logger::get().set_callback({});
            logger::get().set_level(logger::level::OFF);
        }
    };
} // namespace

TEST_F(logger_test, singleton_returns_same_instance)
{
    logger& a = logger::get();
    logger& b = logger::get();
    EXPECT_EQ(&a, &b);
}

TEST_F(logger_test, set_and_get_level_trace)
{
    logger::get().set_level(logger::level::TRACE);
    EXPECT_EQ(logger::get().get_level(), logger::level::TRACE);
}

TEST_F(logger_test, set_and_get_level_debug)
{
    logger::get().set_level(logger::level::DEBUG);
    EXPECT_EQ(logger::get().get_level(), logger::level::DEBUG);
}

TEST_F(logger_test, set_and_get_level_info)
{
    logger::get().set_level(logger::level::INFO);
    EXPECT_EQ(logger::get().get_level(), logger::level::INFO);
}

TEST_F(logger_test, set_and_get_level_warn)
{
    logger::get().set_level(logger::level::WARN);
    EXPECT_EQ(logger::get().get_level(), logger::level::WARN);
}

TEST_F(logger_test, set_and_get_level_err)
{
    logger::get().set_level(logger::level::ERR);
    EXPECT_EQ(logger::get().get_level(), logger::level::ERR);
}

TEST_F(logger_test, set_and_get_level_critical)
{
    logger::get().set_level(logger::level::CRITICAL);
    EXPECT_EQ(logger::get().get_level(), logger::level::CRITICAL);
}

TEST_F(logger_test, set_and_get_level_off)
{
    logger::get().set_level(logger::level::INFO);
    logger::get().set_level(logger::level::OFF);
    EXPECT_EQ(logger::get().get_level(), logger::level::OFF);
}

TEST_F(logger_test, set_level_rejects_invalid_value)
{
    logger::get().set_level(logger::level::WARN);
    // NOLINTNEXTLINE(clang-analyzer-optin.core.EnumCastOutOfRange): deliberately invalid
    EXPECT_THROW(logger::get().set_level(static_cast<logger::level>(99)), std::invalid_argument);
    // NOLINTNEXTLINE(clang-analyzer-optin.core.EnumCastOutOfRange): deliberately invalid
    EXPECT_THROW(logger::get().set_level(static_cast<logger::level>(-1)), std::invalid_argument);
    EXPECT_EQ(logger::get().get_level(), logger::level::WARN);
}

TEST_F(logger_test, log_methods_do_not_throw)
{
    for (const auto lvl : {logger::level::TRACE, logger::level::OFF})
    {
        logger::get().set_level(lvl);
        EXPECT_NO_THROW(logger::get().trace("trace message"));
        EXPECT_NO_THROW(logger::get().debug("debug message"));
        EXPECT_NO_THROW(logger::get().info("info message"));
        EXPECT_NO_THROW(logger::get().warn("warn message"));
        EXPECT_NO_THROW(logger::get().error("error message"));
        EXPECT_NO_THROW(logger::get().critical("critical message"));
    }
}

TEST_F(logger_test, each_log_method_emits_its_message)
{
    logger::get().set_level(logger::level::TRACE);

    struct log_case
    {
        void (logger::*method)(const std::string&) const;
        std::string msg;
    };
    const std::array<log_case, 6> cases = {
        {
         {&logger::trace, "trace output"},
         {&logger::debug, "debug output"},
         {&logger::info, "info output"},
         {&logger::warn, "warn output"},
         {&logger::error, "error output"},
         {&logger::critical, "critical output"},
         }
    };

    for (const auto& c : cases)
    {
        testing::internal::CaptureStderr();
        (logger::get().*c.method)(c.msg);
        const std::string output = testing::internal::GetCapturedStderr();
        EXPECT_NE(output.find(c.msg), std::string::npos) << "Message not found: " << c.msg;
    }
}

TEST_F(logger_test, messages_below_active_level_are_suppressed)
{
    logger::get().set_level(logger::level::ERR);
    testing::internal::CaptureStderr();
    logger::get().info("should not appear");
    logger::get().debug("also hidden");
    const std::string output = testing::internal::GetCapturedStderr();
    EXPECT_EQ(output.find("should not appear"), std::string::npos);
    EXPECT_EQ(output.find("also hidden"), std::string::npos);
}

TEST_F(logger_test, only_messages_at_or_above_level_appear)
{
    logger::get().set_level(logger::level::WARN);
    testing::internal::CaptureStderr();
    logger::get().debug("hidden debug");
    logger::get().info("hidden info");
    logger::get().warn("visible warn");
    logger::get().error("visible error");
    const std::string output = testing::internal::GetCapturedStderr();
    EXPECT_EQ(output.find("hidden debug"), std::string::npos);
    EXPECT_EQ(output.find("hidden info"), std::string::npos);
    EXPECT_NE(output.find("visible warn"), std::string::npos);
    EXPECT_NE(output.find("visible error"), std::string::npos);
}

TEST_F(logger_test, default_output_is_formatted_on_stderr)
{
    logger::get().set_level(logger::level::INFO);
    testing::internal::CaptureStderr();
    logger::get().info("to stderr");
    logger::get().flush();
    const std::string output = testing::internal::GetCapturedStderr();
    EXPECT_NE(output.find("[quant_finance] [info] to stderr"), std::string::npos) << output;
}

TEST_F(logger_test, callback_receives_level_and_message_instead_of_stderr)
{
    std::vector<std::pair<logger::level, std::string>> received;
    logger::get().set_callback(
        [&received](logger::level lvl, const std::string& msg)
        {
            received.emplace_back(lvl, msg);
        }
    );
    logger::get().set_level(logger::level::TRACE);

    testing::internal::CaptureStderr();
    logger::get().trace("t");
    logger::get().debug("d");
    logger::get().info("i");
    logger::get().warn("w");
    logger::get().error("e");
    logger::get().critical("c");
    const std::string output = testing::internal::GetCapturedStderr();

    const std::vector<std::pair<logger::level, std::string>> expected = {
        {   logger::level::TRACE, "t"},
        {   logger::level::DEBUG, "d"},
        {    logger::level::INFO, "i"},
        {    logger::level::WARN, "w"},
        {     logger::level::ERR, "e"},
        {logger::level::CRITICAL, "c"},
    };
    EXPECT_EQ(received, expected);
    EXPECT_TRUE(output.empty()) << output;
}

TEST_F(logger_test, callback_respects_active_level)
{
    std::vector<std::string> received;
    logger::get().set_callback(
        [&received](logger::level, const std::string& msg)
        {
            received.push_back(msg);
        }
    );
    logger::get().set_level(logger::level::WARN);
    logger::get().info("hidden");
    logger::get().warn("shown");
    EXPECT_EQ(received, std::vector<std::string> {"shown"});
}

TEST_F(logger_test, empty_callback_restores_stderr)
{
    logger::get().set_callback(
        [](logger::level, const std::string&)
        {
        }
    );
    logger::get().set_callback({});
    logger::get().set_level(logger::level::INFO);
    testing::internal::CaptureStderr();
    logger::get().info("back on stderr");
    const std::string output = testing::internal::GetCapturedStderr();
    EXPECT_NE(output.find("back on stderr"), std::string::npos) << output;
}

TEST_F(logger_test, concurrent_use_is_safe)
{
    constexpr int threads = 8;
    constexpr int iterations = 500;
    std::atomic<int> received {0};
    logger::get().set_callback(
        [&received](logger::level, const std::string&)
        {
            ++received;
        }
    );
    logger::get().set_level(logger::level::TRACE);

    std::vector<std::thread> workers;
    workers.reserve(threads);
    for (int t = 0; t < threads; ++t)
    {
        workers.emplace_back(
            [t]
            {
                for (int i = 0; i < iterations; ++i)
                {
                    if (t == 0)
                    {
                        // One thread flips the level while the others read it and log.
                        logger::get().set_level(i % 2 == 0 ? logger::level::TRACE : logger::level::INFO);
                    }
                    static_cast<void>(logger::get().get_level());
                    logger::get().info("message");
                }
            }
        );
    }
    for (auto& w : workers)
    {
        w.join();
    }

    // INFO is enabled at both levels the writer alternates between.
    EXPECT_EQ(received.load(), threads * iterations);
}
