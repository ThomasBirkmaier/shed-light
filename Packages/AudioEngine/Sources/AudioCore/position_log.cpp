#include "position_log.hpp"

#include <cstdint>
#include <optional>

namespace shedlight {

auto PositionLog::find(double frame) const noexcept -> Anchor {
  Anchor best;
  for (std::uint64_t number = ring_.count(); number > 0; --number) {
    const std::optional<Anchor> anchor = ring_.read(number - 1);
    if (!anchor.has_value()) {
      break;
    }
    best = *anchor;
    if (static_cast<double>(best.frame) <= frame) {
      break;
    }
  }
  return best;
}

}  // namespace shedlight
