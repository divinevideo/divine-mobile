// Verifies HorizontalMirrorMft type negotiation and in-place mirroring across
// YUY2, NV12, ARGB32, and IYUV frames without requiring hardware or D3D11.
#include <windows.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mftransform.h>
#include <wrl/client.h>

#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>

#include "horizontal_mirror_mft.h"

using Microsoft::WRL::ComPtr;

static bool CheckHr(HRESULT hr, const char* step) {
  if (SUCCEEDED(hr)) return true;
  std::fprintf(stderr, "DIVINE_MIRROR_MFT_FAIL %s 0x%08lx\n", step,
               static_cast<unsigned long>(hr));
  return false;
}

static HRESULT MakeVideoType(const GUID& subtype, UINT32 width, UINT32 height,
                             IMFMediaType** out) {
  ComPtr<IMFMediaType> type;
  HRESULT hr = MFCreateMediaType(&type);
  if (FAILED(hr)) return hr;
  hr = type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
  if (FAILED(hr)) return hr;
  hr = type->SetGUID(MF_MT_SUBTYPE, subtype);
  if (FAILED(hr)) return hr;
  hr = MFSetAttributeSize(type.Get(), MF_MT_FRAME_SIZE, width, height);
  if (FAILED(hr)) return hr;
  *out = type.Detach();
  return S_OK;
}

static bool RunFrameTest(const GUID& subtype, UINT32 width, UINT32 height,
                         const std::vector<uint8_t>& input,
                         const std::vector<uint8_t>& expected,
                         const char* name) {
  ComPtr<IMFTransform> mft;
  if (!CheckHr(CreateHorizontalMirrorMft(&mft), name)) return false;

  ComPtr<IMFMediaType> in_type;
  if (!CheckHr(MakeVideoType(subtype, width, height, &in_type), name)) {
    return false;
  }
  if (!CheckHr(mft->SetInputType(0, in_type.Get(), 0), name)) return false;

  ComPtr<IMFMediaType> out_type;
  if (!CheckHr(mft->GetOutputAvailableType(0, 0, &out_type), name)) {
    return false;
  }
  if (!CheckHr(mft->SetOutputType(0, out_type.Get(), 0), name)) return false;

  ComPtr<IMFMediaBuffer> buf;
  if (!CheckHr(MFCreateMemoryBuffer(static_cast<DWORD>(input.size()), &buf),
               name)) {
    return false;
  }
  BYTE* dst = nullptr;
  if (!CheckHr(buf->Lock(&dst, nullptr, nullptr), name)) return false;
  std::memcpy(dst, input.data(), input.size());
  buf->Unlock();
  if (!CheckHr(buf->SetCurrentLength(static_cast<DWORD>(input.size())), name)) {
    return false;
  }

  ComPtr<IMFSample> sample;
  if (!CheckHr(MFCreateSample(&sample), name)) return false;
  if (!CheckHr(sample->AddBuffer(buf.Get()), name)) return false;
  if (!CheckHr(mft->ProcessInput(0, sample.Get(), 0), name)) return false;

  MFT_OUTPUT_DATA_BUFFER out_buf{};
  DWORD status = 0;
  if (!CheckHr(mft->ProcessOutput(0, 1, &out_buf, &status), name)) {
    return false;
  }
  if (!out_buf.pSample) {
    std::fprintf(stderr, "DIVINE_MIRROR_MFT_FAIL %s null_sample\n", name);
    return false;
  }
  ComPtr<IMFSample> out_sample;
  out_sample.Attach(out_buf.pSample);
  ComPtr<IMFMediaBuffer> res_buf;
  if (!CheckHr(out_sample->ConvertToContiguousBuffer(&res_buf), name)) {
    return false;
  }
  BYTE* res = nullptr;
  DWORD res_len = 0;
  if (!CheckHr(res_buf->Lock(&res, nullptr, &res_len), name)) return false;
  const bool match = res_len == expected.size() &&
                     std::memcmp(res, expected.data(), expected.size()) == 0;
  res_buf->Unlock();
  if (!match) {
    std::fprintf(stderr, "DIVINE_MIRROR_MFT_FAIL %s pixel_mismatch\n", name);
    return false;
  }
  return true;
}

int main() {
  if (!CheckHr(CoInitializeEx(nullptr, COINIT_MULTITHREADED), "com")) return 1;
  if (!CheckHr(MFStartup(MF_VERSION), "mfstartup")) {
    CoUninitialize();
    return 1;
  }
  bool ok = true;
  // YUY2 4x1: left red pair (Y=81,U=90,Y=81,V=240), right blue pair (Y=41,U=240,Y=41,V=110)
  ok = RunFrameTest(MFVideoFormat_YUY2, 4, 1,
                    {81, 90, 82, 240, 41, 240, 42, 110},
                    {42, 240, 41, 110, 82, 90, 81, 240}, "yuy2") &&
       ok;
  // NV12 4x2: Y (8 bytes) + UV (4 bytes)
  ok = RunFrameTest(MFVideoFormat_NV12, 4, 2,
                    {1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 20, 21},
                    {4, 3, 2, 1, 8, 7, 6, 5, 20, 21, 10, 11}, "nv12") &&
       ok;
  // ARGB32 2x1
  ok = RunFrameTest(MFVideoFormat_ARGB32, 2, 1,
                    {1, 2, 3, 4, 5, 6, 7, 8},
                    {5, 6, 7, 8, 1, 2, 3, 4}, "argb32") &&
       ok;
  // IYUV 4x2: Y (8) + U (2) + V (2)
  ok = RunFrameTest(MFVideoFormat_IYUV, 4, 2,
                    {1, 2, 3, 4, 5, 6, 7, 8, 10, 20, 30, 40},
                    {4, 3, 2, 1, 8, 7, 6, 5, 20, 10, 40, 30}, "iyuv") &&
       ok;
  MFShutdown();
  CoUninitialize();
  if (ok) std::puts("DIVINE_MIRROR_MFT_PASS");
  return ok ? 0 : 1;
}
