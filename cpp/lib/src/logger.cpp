#include <cstdio>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <utility>

#include <spdlog/logger.h>
#include <spdlog/pattern_formatter.h>
#include <spdlog/sinks/sink.h>

#include "quant_finance/logger.hpp"

using namespace qf;

/// @cond INTERNAL
/**
 * Sink that writes formatted messages to stderr, or forwards them to a user
 * callback when one is set. The callback is copied under the lock and invoked
 * after releasing it, so a callback that blocks (e.g. acquiring the Python GIL)
 * cannot deadlock against another thread that is logging.
 */
class logger::sink final : public spdlog::sinks::sink
{
  public:
    sink() :
        m_formatter(std::make_unique<spdlog::pattern_formatter>())
    {
    }

    void log(const spdlog::details::log_msg& msg) override
    {
        callback cb;
        {
            const std::scoped_lock lock(m_mutex);
            cb = m_callback;
            if (!cb)
            {
                spdlog::memory_buf_t formatted;
                m_formatter->format(msg, formatted);
                std::fwrite(formatted.data(), 1, formatted.size(), stderr);
                return;
            }
        }
        // logger::level mirrors spdlog::level::level_enum numerically.
        cb(static_cast<logger::level>(msg.level), std::string(msg.payload.data(), msg.payload.size()));
    }

    void flush() override
    {
        std::fflush(stderr);
    }

    void set_pattern(const std::string& pattern) override
    {
        set_formatter(std::make_unique<spdlog::pattern_formatter>(pattern));
    }

    void set_formatter(std::unique_ptr<spdlog::formatter> sink_formatter) override
    {
        const std::scoped_lock lock(m_mutex);
        m_formatter = std::move(sink_formatter);
    }

    void set_callback(callback cb)
    {
        const std::scoped_lock lock(m_mutex);
        m_callback = std::move(cb);
    }

  private:
    std::mutex m_mutex;
    std::unique_ptr<spdlog::formatter> m_formatter;
    callback m_callback;
};
/// @endcond

logger& logger::get()
{
    static logger instance;
    return instance;
}

// The spdlog logger is deliberately not registered in spdlog's global registry,
// so the name cannot clash with another copy of this library or the host program.
logger::logger() :
    m_sink(std::make_shared<sink>()),
    m_logger(std::make_shared<spdlog::logger>("quant_finance", m_sink))
{
    set_level(level::OFF);
    m_sink->set_pattern("[%Y-%m-%d %H:%M:%S] [%n] [%l] %v");
}

void logger::flush() const
{
    m_logger->flush();
}

void logger::set_callback(callback cb)
{
    m_sink->set_callback(std::move(cb));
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
