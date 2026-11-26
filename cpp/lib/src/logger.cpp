#include <stdexcept>
#include <string>

#include <spdlog/logger.h>
#include <spdlog/sinks/stdout_sinks.h> // stderr_logger_mt

#include "quant_finance/logger.hpp"

using namespace qf;

logger& logger::get()
{
    static logger instance;
    return instance;
}

logger::logger() :
    m_logger(spdlog::stderr_logger_mt("quant_finance"))
{
    set_level(level::OFF);
    m_logger->set_pattern("[%Y-%m-%d %H:%M:%S] [%l] %v");
}

void logger::set_level(const level log_level)
{
    auto spdlog_level = [log_level]() -> spdlog::level::level_enum
    {
        switch (log_level)
        {
            case level::TRACE:
                return spdlog::level::level_enum::trace;
            case level::DEBUG:
                return spdlog::level::level_enum::debug;
            case level::INFO:
                return spdlog::level::level_enum::info;
            case level::WARN:
                return spdlog::level::level_enum::warn;
            case level::ERR:
                return spdlog::level::level_enum::err;
            case level::CRITICAL:
                return spdlog::level::level_enum::critical;
            case level::OFF:
                return spdlog::level::level_enum::off;
        }
        // Reachable when an out-of-range value is cast to level (e.g. from Python).
        throw std::invalid_argument("Invalid log level: " + std::to_string(static_cast<int>(log_level)));
    }();
    m_logger->set_level(spdlog_level);
    m_level = log_level;
}

logger::level logger::get_level() const
{
    return m_level;
}

void logger::trace(const std::string& msg) const
{
    m_logger->trace(msg);
}

void logger::debug(const std::string& msg) const
{
    m_logger->debug(msg);
}

void logger::info(const std::string& msg) const
{
    m_logger->info(msg);
}

void logger::warn(const std::string& msg) const
{
    m_logger->warn(msg);
}

void logger::error(const std::string& msg) const
{
    m_logger->error(msg);
}

void logger::critical(const std::string& msg) const
{
    m_logger->critical(msg);
}
