#include "pixel_transform.h"
#include "check.h"

using Bytes = std::vector<uint8_t>;

int main() {
  // 4-byte-per-pixel (ARGB32/RGBA)
  const Bytes original = {
      1,2,3,4, 5,6,7,8, 9,10,11,12, 99,98,97,96,
      13,14,15,16, 17,18,19,20, 21,22,23,24, 95,94,93,92};
  const Bytes reversed = {
      9,10,11,12, 5,6,7,8, 1,2,3,4, 99,98,97,96,
      21,22,23,24, 17,18,19,20, 13,14,15,16, 95,94,93,92};
  auto pixels = original;
  CHECK(divine_capture::MirrorFourByteRows(pixels.data(), 16, 3, 2));
  CHECK_BYTES(pixels, reversed);
  CHECK(divine_capture::MirrorFourByteRows(pixels.data() + 16, -16, 3, 2));
  CHECK_BYTES(pixels, original);
  Bytes even = {1,2,3,4, 5,6,7,8};
  CHECK(divine_capture::MirrorFourByteRows(even.data(), 8, 2, 1));
  CHECK_BYTES(even, (Bytes{5,6,7,8, 1,2,3,4}));
  Bytes single = {1,2,3,4, 99,98,97,96};
  CHECK(divine_capture::MirrorFourByteRows(single.data(), 8, 1, 1));
  CHECK_BYTES(single, (Bytes{1,2,3,4, 99,98,97,96}));
  CHECK(!divine_capture::MirrorFourByteRows(nullptr, 16, 3, 2));
  CHECK(!divine_capture::MirrorFourByteRows(pixels.data(), 8, 3, 2));
  CHECK(!divine_capture::MirrorFourByteRows(pixels.data(), -8, 3, 2));
  CHECK(!divine_capture::MirrorFourByteRows(pixels.data(), 16, 0, 2));
  CHECK_BYTES(pixels, original);

  // 1-byte-per-pixel (Y / planar chroma)
  Bytes gray = {1, 2, 3, 99, 4, 5, 6, 98};
  CHECK(divine_capture::MirrorByteRows(gray.data(), 4, 3, 2));
  CHECK_BYTES(gray, (Bytes{3, 2, 1, 99, 6, 5, 4, 98}));
  CHECK(divine_capture::MirrorByteRows(gray.data() + 4, -4, 3, 2));
  CHECK_BYTES(gray, (Bytes{1, 2, 3, 99, 4, 5, 6, 98}));
  CHECK(!divine_capture::MirrorByteRows(nullptr, 4, 3, 2));
  CHECK(!divine_capture::MirrorByteRows(gray.data(), 2, 3, 2));

  // 2-byte pairs (NV12 UV plane)
  Bytes uv = {10, 11, 20, 21, 30, 31, 99, 98};
  CHECK(divine_capture::MirrorTwoByteRows(uv.data(), 8, 3, 1));
  CHECK_BYTES(uv, (Bytes{30, 31, 20, 21, 10, 11, 99, 98}));
  CHECK(!divine_capture::MirrorTwoByteRows(uv.data(), 4, 3, 1));

  // YUY2 (odd pair count = 3 pairs = 6 pixels, with 2 padding bytes)
  Bytes yuy2 = {
      10, 100, 11, 101, 20, 110, 21, 111, 30, 120, 31, 121, 99, 98};
  CHECK(divine_capture::MirrorYuy2Rows(yuy2.data(), 14, 6, 1));
  CHECK_BYTES(yuy2, (Bytes{
      31, 120, 30, 121, 21, 110, 20, 111, 11, 100, 10, 101, 99, 98}));
  CHECK(divine_capture::MirrorYuy2Rows(yuy2.data(), 14, 6, 1));
  CHECK_BYTES(yuy2, (Bytes{
      10, 100, 11, 101, 20, 110, 21, 111, 30, 120, 31, 121, 99, 98}));
  CHECK(!divine_capture::MirrorYuy2Rows(yuy2.data(), 14, 5, 1));
  CHECK(!divine_capture::MirrorYuy2Rows(yuy2.data(), 10, 6, 1));

  // UYVY (odd pair count = 3 pairs = 6 pixels)
  Bytes uyvy = {
      100, 10, 101, 11, 110, 20, 111, 21, 120, 30, 121, 31};
  CHECK(divine_capture::MirrorUyvyRows(uyvy.data(), 12, 6, 1));
  CHECK_BYTES(uyvy, (Bytes{
      120, 31, 121, 30, 110, 21, 111, 20, 100, 11, 101, 10}));
  CHECK(!divine_capture::MirrorUyvyRows(uyvy.data(), 12, 3, 1));

  return FinishTests("pixel_transform_test");
}
