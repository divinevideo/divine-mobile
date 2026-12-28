#pragma once

#include <cstddef>
#include <cstdint>
#include <utility>

namespace divine_capture {
// scan0 points at the displayed top row; padding and row order stay intact.
inline bool MirrorByteRows(uint8_t* scan0, ptrdiff_t stride,
                           int width, int height) {
  if (!scan0 || width <= 0 || height <= 0) return false;
  const ptrdiff_t row_bytes = static_cast<ptrdiff_t>(width);
  if (stride >= 0 ? stride < row_bytes : stride > -row_bytes) return false;
  for (int row = 0; row < height; ++row) {
    auto* pixels = scan0 + static_cast<ptrdiff_t>(row) * stride;
    for (int left = 0; left < width / 2; ++left) {
      std::swap(pixels[left], pixels[width - 1 - left]);
    }
  }
  return true;
}

inline bool MirrorTwoByteRows(uint8_t* scan0, ptrdiff_t stride,
                              int pairs, int height) {
  if (!scan0 || pairs <= 0 || height <= 0) return false;
  const ptrdiff_t row_bytes = static_cast<ptrdiff_t>(pairs) * 2;
  if (stride >= 0 ? stride < row_bytes : stride > -row_bytes) return false;
  for (int row = 0; row < height; ++row) {
    auto* pixels = scan0 + static_cast<ptrdiff_t>(row) * stride;
    for (int left = 0; left < pairs / 2; ++left) {
      const int right = pairs - 1 - left;
      std::swap(pixels[left * 2 + 0], pixels[right * 2 + 0]);
      std::swap(pixels[left * 2 + 1], pixels[right * 2 + 1]);
    }
  }
  return true;
}

inline bool MirrorFourByteRows(uint8_t* scan0, ptrdiff_t stride,
                               int width, int height) {
  if (!scan0 || width <= 0 || height <= 0) return false;
  const ptrdiff_t row_bytes = static_cast<ptrdiff_t>(width) * 4;
  if (stride >= 0 ? stride < row_bytes : stride > -row_bytes) return false;
  for (int row = 0; row < height; ++row) {
    auto* pixels = scan0 + static_cast<ptrdiff_t>(row) * stride;
    for (int left = 0; left < width / 2; ++left) {
      for (int channel = 0; channel < 4; ++channel) {
        std::swap(pixels[left * 4 + channel],
                  pixels[(width - 1 - left) * 4 + channel]);
      }
    }
  }
  return true;
}

// YUY2 macropixels store [Y0, U, Y1, V] for two adjacent pixels.
// Horizontal mirroring reverses macropixels and swaps Y0 <-> Y1 within each.
inline bool MirrorYuy2Rows(uint8_t* scan0, ptrdiff_t stride,
                           int width, int height) {
  if (!scan0 || width <= 0 || (width % 2) != 0 || height <= 0) return false;
  const ptrdiff_t row_bytes = static_cast<ptrdiff_t>(width) * 2;
  if (stride >= 0 ? stride < row_bytes : stride > -row_bytes) return false;
  const int pairs = width / 2;
  for (int row = 0; row < height; ++row) {
    auto* pixels = scan0 + static_cast<ptrdiff_t>(row) * stride;
    for (int left = 0; left < pairs / 2; ++left) {
      const int right = pairs - 1 - left;
      uint8_t* lp = pixels + left * 4;
      uint8_t* rp = pixels + right * 4;
      const uint8_t ly0 = lp[0], lu = lp[1], ly1 = lp[2], lv = lp[3];
      lp[0] = rp[2];
      lp[1] = rp[1];
      lp[2] = rp[0];
      lp[3] = rp[3];
      rp[0] = ly1;
      rp[1] = lu;
      rp[2] = ly0;
      rp[3] = lv;
    }
    if ((pairs % 2) != 0) {
      uint8_t* mid = pixels + (pairs / 2) * 4;
      std::swap(mid[0], mid[2]);
    }
  }
  return true;
}

// UYVY macropixels store [U, Y0, V, Y1] for two adjacent pixels.
// Horizontal mirroring reverses macropixels and swaps Y0 <-> Y1 within each.
inline bool MirrorUyvyRows(uint8_t* scan0, ptrdiff_t stride,
                           int width, int height) {
  if (!scan0 || width <= 0 || (width % 2) != 0 || height <= 0) return false;
  const ptrdiff_t row_bytes = static_cast<ptrdiff_t>(width) * 2;
  if (stride >= 0 ? stride < row_bytes : stride > -row_bytes) return false;
  const int pairs = width / 2;
  for (int row = 0; row < height; ++row) {
    auto* pixels = scan0 + static_cast<ptrdiff_t>(row) * stride;
    for (int left = 0; left < pairs / 2; ++left) {
      const int right = pairs - 1 - left;
      uint8_t* lp = pixels + left * 4;
      uint8_t* rp = pixels + right * 4;
      const uint8_t lu = lp[0], ly0 = lp[1], lv = lp[2], ly1 = lp[3];
      lp[0] = rp[0];
      lp[1] = rp[3];
      lp[2] = rp[2];
      lp[3] = rp[1];
      rp[0] = lu;
      rp[1] = ly1;
      rp[2] = lv;
      rp[3] = ly0;
    }
    if ((pairs % 2) != 0) {
      uint8_t* mid = pixels + (pairs / 2) * 4;
      std::swap(mid[1], mid[3]);
    }
  }
  return true;
}
}  // namespace divine_capture
