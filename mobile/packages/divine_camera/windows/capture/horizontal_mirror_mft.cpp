#include "horizontal_mirror_mft.h"

#include <windows.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <wrl/client.h>
#include <wrl/implements.h>

#include <algorithm>
#include <cstdint>
#include <cstring>
#include <mutex>

#include "pixel_transform.h"

using Microsoft::WRL::ClassicCom;
using Microsoft::WRL::ComPtr;
using Microsoft::WRL::Make;
using Microsoft::WRL::RuntimeClass;
using Microsoft::WRL::RuntimeClassFlags;

namespace {

// FourCC 'I420' media subtype GUID (same planar layout as IYUV).
constexpr GUID kVideoFormatI420 = {
    0x30323449, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xaa, 0x00, 0x38, 0x9b, 0x71}};

constexpr GUID kSupportedSubtypes[] = {
    MFVideoFormat_YUY2,
    MFVideoFormat_NV12,
    MFVideoFormat_ARGB32,
    MFVideoFormat_RGB32,
    MFVideoFormat_UYVY,
    MFVideoFormat_IYUV,
    kVideoFormatI420,
    MFVideoFormat_YV12,
};

bool IsSupportedSubtype(const GUID& subtype) {
  for (const auto& candidate : kSupportedSubtypes) {
    if (candidate == subtype) return true;
  }
  return false;
}

bool IsFourByteSubtype(const GUID& subtype) {
  return subtype == MFVideoFormat_ARGB32 || subtype == MFVideoFormat_RGB32;
}

bool IsPacked422Subtype(const GUID& subtype) {
  return subtype == MFVideoFormat_YUY2 || subtype == MFVideoFormat_UYVY;
}

bool IsPlanar420Subtype(const GUID& subtype) {
  return subtype == MFVideoFormat_IYUV || subtype == kVideoFormatI420 ||
         subtype == MFVideoFormat_YV12;
}

DWORD DefaultStrideFor(const GUID& subtype, UINT32 width) {
  if (IsFourByteSubtype(subtype)) return width * 4;
  if (IsPacked422Subtype(subtype)) return width * 2;
  return width;  // NV12 / IYUV / I420 / YV12 Y plane stride.
}

DWORD MinSampleSizeFor(const GUID& subtype, UINT32 width, UINT32 height) {
  if (IsFourByteSubtype(subtype)) return width * height * 4;
  if (IsPacked422Subtype(subtype)) return width * height * 2;
  // NV12 / IYUV / I420 / YV12: 12 bits per pixel (Y + UV/U+V).
  return width * height + (width * height) / 2;
}

bool ValidateVideoType(IMFMediaType* type, GUID* out_subtype,
                       UINT32* out_width, UINT32* out_height) {
  if (!type) return false;
  GUID major = GUID_NULL;
  GUID subtype = GUID_NULL;
  if (FAILED(type->GetGUID(MF_MT_MAJOR_TYPE, &major)) ||
      major != MFMediaType_Video) {
    return false;
  }
  if (FAILED(type->GetGUID(MF_MT_SUBTYPE, &subtype)) ||
      !IsSupportedSubtype(subtype)) {
    return false;
  }
  UINT32 width = 0, height = 0;
  if (FAILED(MFGetAttributeSize(type, MF_MT_FRAME_SIZE, &width, &height)) ||
      width == 0 || height == 0) {
    return false;
  }
  if ((IsPacked422Subtype(subtype) || subtype == MFVideoFormat_NV12 ||
       IsPlanar420Subtype(subtype)) &&
      (width % 2) != 0) {
    return false;
  }
  if ((subtype == MFVideoFormat_NV12 || IsPlanar420Subtype(subtype)) &&
      (height % 2) != 0) {
    return false;
  }
  if (out_subtype) *out_subtype = subtype;
  if (out_width) *out_width = width;
  if (out_height) *out_height = height;
  return true;
}

HRESULT CloneMediaType(IMFMediaType* source, IMFMediaType** out) {
  ComPtr<IMFMediaType> copy;
  HRESULT hr = MFCreateMediaType(&copy);
  if (FAILED(hr)) return hr;
  hr = source->CopyAllItems(copy.Get());
  if (FAILED(hr)) return hr;
  *out = copy.Detach();
  return S_OK;
}

bool MirrorContiguousBuffer(uint8_t* raw, size_t len, const GUID& subtype,
                            int width, int height, LONG signed_stride) {
  const ptrdiff_t abs_stride =
      signed_stride == 0
          ? static_cast<ptrdiff_t>(
                DefaultStrideFor(subtype, static_cast<UINT32>(width)))
          : (signed_stride < 0 ? -signed_stride : signed_stride);
  if (IsFourByteSubtype(subtype)) {
    if (len < static_cast<size_t>(abs_stride) * static_cast<size_t>(height)) {
      return false;
    }
    return divine_capture::MirrorFourByteRows(raw, abs_stride, width, height);
  }
  if (subtype == MFVideoFormat_YUY2) {
    if (len < static_cast<size_t>(abs_stride) * static_cast<size_t>(height)) {
      return false;
    }
    return divine_capture::MirrorYuy2Rows(raw, abs_stride, width, height);
  }
  if (subtype == MFVideoFormat_UYVY) {
    if (len < static_cast<size_t>(abs_stride) * static_cast<size_t>(height)) {
      return false;
    }
    return divine_capture::MirrorUyvyRows(raw, abs_stride, width, height);
  }
  if (subtype == MFVideoFormat_NV12) {
    const size_t y_bytes =
        static_cast<size_t>(abs_stride) * static_cast<size_t>(height);
    const size_t uv_bytes =
        static_cast<size_t>(abs_stride) * static_cast<size_t>(height / 2);
    if (len < y_bytes + uv_bytes) return false;
    return divine_capture::MirrorByteRows(raw, abs_stride, width, height) &&
           divine_capture::MirrorTwoByteRows(raw + y_bytes, abs_stride,
                                             width / 2, height / 2);
  }
  if (IsPlanar420Subtype(subtype)) {
    const ptrdiff_t chroma_stride = abs_stride / 2;
    const size_t y_bytes =
        static_cast<size_t>(abs_stride) * static_cast<size_t>(height);
    const size_t c_bytes =
        static_cast<size_t>(chroma_stride) * static_cast<size_t>(height / 2);
    if (chroma_stride < width / 2 || len < y_bytes + 2 * c_bytes) return false;
    return divine_capture::MirrorByteRows(raw, abs_stride, width, height) &&
           divine_capture::MirrorByteRows(raw + y_bytes, chroma_stride,
                                          width / 2, height / 2) &&
           divine_capture::MirrorByteRows(raw + y_bytes + c_bytes,
                                          chroma_stride, width / 2, height / 2);
  }
  return false;
}

class HorizontalMirrorMft
    : public RuntimeClass<RuntimeClassFlags<ClassicCom>, IMFTransform> {
 public:
  HRESULT Init() {
    HRESULT hr = MFCreateAttributes(&attributes_, 4);
    if (FAILED(hr)) return hr;
    attributes_->SetUINT32(MF_TRANSFORM_ASYNC, FALSE);
    attributes_->SetUINT32(MFT_SUPPORT_DYNAMIC_FORMAT_CHANGE, FALSE);
    attributes_->SetUINT32(MF_SA_D3D_AWARE, FALSE);
    attributes_->SetUINT32(MF_SA_D3D11_AWARE, FALSE);
    return S_OK;
  }

  STDMETHODIMP GetStreamLimits(DWORD* pdwInputMinimum, DWORD* pdwInputMaximum,
                               DWORD* pdwOutputMinimum,
                               DWORD* pdwOutputMaximum) override {
    if (!pdwInputMinimum || !pdwInputMaximum || !pdwOutputMinimum ||
        !pdwOutputMaximum) {
      return E_POINTER;
    }
    *pdwInputMinimum = 1;
    *pdwInputMaximum = 1;
    *pdwOutputMinimum = 1;
    *pdwOutputMaximum = 1;
    return S_OK;
  }

  STDMETHODIMP GetStreamCount(DWORD* pcInputStreams,
                              DWORD* pcOutputStreams) override {
    if (!pcInputStreams || !pcOutputStreams) return E_POINTER;
    *pcInputStreams = 1;
    *pcOutputStreams = 1;
    return S_OK;
  }

  STDMETHODIMP GetStreamIDs(DWORD, DWORD*, DWORD, DWORD*) override {
    return E_NOTIMPL;
  }

  STDMETHODIMP GetInputStreamInfo(DWORD dwInputStreamID,
                                  MFT_INPUT_STREAM_INFO* pStreamInfo) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pStreamInfo) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    pStreamInfo->hnsMaxLatency = 0;
    pStreamInfo->dwFlags = MFT_INPUT_STREAM_WHOLE_SAMPLES |
                           MFT_INPUT_STREAM_SINGLE_SAMPLE_PER_BUFFER |
                           MFT_INPUT_STREAM_FIXED_SAMPLE_SIZE;
    pStreamInfo->cbSize =
        input_type_ ? MinSampleSizeFor(subtype_, width_, height_) : 0;
    pStreamInfo->cbMaxLookahead = 0;
    pStreamInfo->cbAlignment = 0;
    return S_OK;
  }

  STDMETHODIMP GetOutputStreamInfo(
      DWORD dwOutputStreamID, MFT_OUTPUT_STREAM_INFO* pStreamInfo) override {
    if (dwOutputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pStreamInfo) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    pStreamInfo->dwFlags = MFT_OUTPUT_STREAM_WHOLE_SAMPLES |
                           MFT_OUTPUT_STREAM_SINGLE_SAMPLE_PER_BUFFER |
                           MFT_OUTPUT_STREAM_FIXED_SAMPLE_SIZE |
                           MFT_OUTPUT_STREAM_PROVIDES_SAMPLES;
    pStreamInfo->cbSize =
        output_type_ ? MinSampleSizeFor(subtype_, width_, height_) : 0;
    pStreamInfo->cbAlignment = 0;
    return S_OK;
  }

  STDMETHODIMP GetAttributes(IMFAttributes** pAttributes) override {
    if (!pAttributes) return E_POINTER;
    return attributes_.CopyTo(pAttributes);
  }

  STDMETHODIMP GetInputStreamAttributes(DWORD dwInputStreamID,
                                        IMFAttributes** pAttributes) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pAttributes) return E_POINTER;
    return E_NOTIMPL;
  }

  STDMETHODIMP GetOutputStreamAttributes(DWORD dwOutputStreamID,
                                         IMFAttributes** pAttributes) override {
    if (dwOutputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pAttributes) return E_POINTER;
    return E_NOTIMPL;
  }

  STDMETHODIMP DeleteInputStream(DWORD) override { return E_NOTIMPL; }
  STDMETHODIMP AddInputStreams(DWORD, DWORD*) override { return E_NOTIMPL; }

  STDMETHODIMP GetInputAvailableType(DWORD dwInputStreamID, DWORD dwTypeIndex,
                                     IMFMediaType** ppType) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!ppType) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    if (output_type_) {
      if (dwTypeIndex > 0) return MF_E_NO_MORE_TYPES;
      return CloneMediaType(output_type_.Get(), ppType);
    }
    constexpr DWORD kCount =
        static_cast<DWORD>(sizeof(kSupportedSubtypes) / sizeof(GUID));
    if (dwTypeIndex >= kCount) return MF_E_NO_MORE_TYPES;
    ComPtr<IMFMediaType> partial;
    HRESULT hr = MFCreateMediaType(&partial);
    if (FAILED(hr)) return hr;
    hr = partial->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
    if (FAILED(hr)) return hr;
    hr = partial->SetGUID(MF_MT_SUBTYPE, kSupportedSubtypes[dwTypeIndex]);
    if (FAILED(hr)) return hr;
    *ppType = partial.Detach();
    return S_OK;
  }

  STDMETHODIMP GetOutputAvailableType(DWORD dwOutputStreamID, DWORD dwTypeIndex,
                                      IMFMediaType** ppType) override {
    if (dwOutputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!ppType) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    if (!input_type_) return MF_E_TRANSFORM_TYPE_NOT_SET;
    if (dwTypeIndex > 0) return MF_E_NO_MORE_TYPES;
    return CloneMediaType(input_type_.Get(), ppType);
  }

  STDMETHODIMP SetInputType(DWORD dwInputStreamID, IMFMediaType* pType,
                            DWORD dwFlags) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    std::lock_guard<std::mutex> lk(mu_);
    if (!pType) {
      if (!(dwFlags & MFT_SET_TYPE_TEST_ONLY)) {
        input_type_.Reset();
        pending_sample_.Reset();
      }
      return S_OK;
    }
    GUID subtype = GUID_NULL;
    UINT32 width = 0, height = 0;
    if (!ValidateVideoType(pType, &subtype, &width, &height)) {
      return MF_E_INVALIDMEDIATYPE;
    }
    if (dwFlags & MFT_SET_TYPE_TEST_ONLY) return S_OK;

    ComPtr<IMFMediaType> copy;
    HRESULT hr = CloneMediaType(pType, &copy);
    if (FAILED(hr)) return hr;
    if (output_type_ &&
        (subtype != subtype_ || width != width_ || height != height_)) {
      output_type_.Reset();
    }
    input_type_ = copy;
    subtype_ = subtype;
    width_ = width;
    height_ = height;
    UINT32 raw_stride = 0;
    if (SUCCEEDED(pType->GetUINT32(MF_MT_DEFAULT_STRIDE, &raw_stride))) {
      stride_ = static_cast<LONG>(raw_stride);
    } else {
      stride_ = static_cast<LONG>(DefaultStrideFor(subtype, width));
    }
    pending_sample_.Reset();
    return S_OK;
  }

  STDMETHODIMP SetOutputType(DWORD dwOutputStreamID, IMFMediaType* pType,
                             DWORD dwFlags) override {
    if (dwOutputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    std::lock_guard<std::mutex> lk(mu_);
    if (!pType) {
      if (!(dwFlags & MFT_SET_TYPE_TEST_ONLY)) {
        output_type_.Reset();
        pending_sample_.Reset();
      }
      return S_OK;
    }
    GUID subtype = GUID_NULL;
    UINT32 width = 0, height = 0;
    if (!ValidateVideoType(pType, &subtype, &width, &height)) {
      return MF_E_INVALIDMEDIATYPE;
    }
    if (input_type_ &&
        (subtype != subtype_ || width != width_ || height != height_)) {
      return MF_E_INVALIDMEDIATYPE;
    }
    if (dwFlags & MFT_SET_TYPE_TEST_ONLY) return S_OK;

    ComPtr<IMFMediaType> copy;
    HRESULT hr = CloneMediaType(pType, &copy);
    if (FAILED(hr)) return hr;
    output_type_ = copy;
    subtype_ = subtype;
    width_ = width;
    height_ = height;
    if (!input_type_) {
      UINT32 raw_stride = 0;
      if (SUCCEEDED(pType->GetUINT32(MF_MT_DEFAULT_STRIDE, &raw_stride))) {
        stride_ = static_cast<LONG>(raw_stride);
      } else {
        stride_ = static_cast<LONG>(DefaultStrideFor(subtype, width));
      }
    }
    return S_OK;
  }

  STDMETHODIMP GetInputCurrentType(DWORD dwInputStreamID,
                                   IMFMediaType** ppType) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!ppType) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    if (!input_type_) return MF_E_TRANSFORM_TYPE_NOT_SET;
    return CloneMediaType(input_type_.Get(), ppType);
  }

  STDMETHODIMP GetOutputCurrentType(DWORD dwOutputStreamID,
                                    IMFMediaType** ppType) override {
    if (dwOutputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!ppType) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    if (!output_type_) return MF_E_TRANSFORM_TYPE_NOT_SET;
    return CloneMediaType(output_type_.Get(), ppType);
  }

  STDMETHODIMP GetInputStatus(DWORD dwInputStreamID,
                              DWORD* pdwFlags) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pdwFlags) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    *pdwFlags = pending_sample_ ? 0 : MFT_INPUT_STATUS_ACCEPT_DATA;
    return S_OK;
  }

  STDMETHODIMP GetOutputStatus(DWORD* pdwFlags) override {
    if (!pdwFlags) return E_POINTER;
    std::lock_guard<std::mutex> lk(mu_);
    *pdwFlags = pending_sample_ ? MFT_OUTPUT_STATUS_SAMPLE_READY : 0;
    return S_OK;
  }

  STDMETHODIMP SetOutputBounds(LONGLONG, LONGLONG) override {
    return E_NOTIMPL;
  }

  STDMETHODIMP ProcessEvent(DWORD dwInputStreamID, IMFMediaEvent*) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    return E_NOTIMPL;
  }

  STDMETHODIMP ProcessMessage(MFT_MESSAGE_TYPE eMessage, ULONG_PTR) override {
    std::lock_guard<std::mutex> lk(mu_);
    switch (eMessage) {
      case MFT_MESSAGE_COMMAND_FLUSH:
        pending_sample_.Reset();
        return S_OK;
      case MFT_MESSAGE_COMMAND_DRAIN:
      case MFT_MESSAGE_NOTIFY_BEGIN_STREAMING:
      case MFT_MESSAGE_NOTIFY_END_STREAMING:
      case MFT_MESSAGE_NOTIFY_START_OF_STREAM:
      case MFT_MESSAGE_NOTIFY_END_OF_STREAM:
        return S_OK;
      case MFT_MESSAGE_SET_D3D_MANAGER:
        return E_NOTIMPL;
      default:
        return S_OK;
    }
  }

  STDMETHODIMP ProcessInput(DWORD dwInputStreamID, IMFSample* pSample,
                            DWORD dwFlags) override {
    if (dwInputStreamID != 0) return MF_E_INVALIDSTREAMNUMBER;
    if (!pSample) return E_POINTER;
    if (dwFlags != 0) return E_INVALIDARG;
    std::lock_guard<std::mutex> lk(mu_);
    if (!input_type_ || !output_type_) return MF_E_TRANSFORM_TYPE_NOT_SET;
    if (pending_sample_) return MF_E_NOTACCEPTING;
    pending_sample_ = pSample;
    return S_OK;
  }

  STDMETHODIMP ProcessOutput(DWORD dwFlags, DWORD cOutputBufferCount,
                             MFT_OUTPUT_DATA_BUFFER* pOutputSamples,
                             DWORD* pdwStatus) override {
    if (dwFlags != 0) return E_INVALIDARG;
    if (!pOutputSamples || !pdwStatus) return E_POINTER;
    if (cOutputBufferCount < 1) return E_INVALIDARG;
    *pdwStatus = 0;

    ComPtr<IMFSample> sample;
    GUID subtype = GUID_NULL;
    UINT32 width = 0, height = 0;
    LONG stride = 0;
    {
      std::lock_guard<std::mutex> lk(mu_);
      if (!input_type_ || !output_type_) return MF_E_TRANSFORM_TYPE_NOT_SET;
      if (!pending_sample_) return MF_E_TRANSFORM_NEED_MORE_INPUT;
      sample = std::move(pending_sample_);
      subtype = subtype_;
      width = width_;
      height = height_;
      stride = stride_;
    }

    ComPtr<IMFMediaBuffer> buffer;
    HRESULT hr = sample->ConvertToContiguousBuffer(&buffer);
    if (FAILED(hr)) return hr;

    bool mirrored = false;
    // Prefer Lock2D for single-plane packed formats to honor pitched surfaces.
    if (IsFourByteSubtype(subtype) || IsPacked422Subtype(subtype)) {
      ComPtr<IMF2DBuffer> buf2d;
      if (SUCCEEDED(buffer.As(&buf2d))) {
        BYTE* scan0 = nullptr;
        LONG pitch = 0;
        if (SUCCEEDED(buf2d->Lock2D(&scan0, &pitch))) {
          if (IsFourByteSubtype(subtype)) {
            mirrored = divine_capture::MirrorFourByteRows(
                scan0, pitch, static_cast<int>(width),
                static_cast<int>(height));
          } else if (subtype == MFVideoFormat_YUY2) {
            mirrored = divine_capture::MirrorYuy2Rows(
                scan0, pitch, static_cast<int>(width),
                static_cast<int>(height));
          } else if (subtype == MFVideoFormat_UYVY) {
            mirrored = divine_capture::MirrorUyvyRows(
                scan0, pitch, static_cast<int>(width),
                static_cast<int>(height));
          }
          buf2d->Unlock2D();
        }
      }
    }

    if (!mirrored) {
      BYTE* raw = nullptr;
      DWORD max_len = 0, cur_len = 0;
      hr = buffer->Lock(&raw, &max_len, &cur_len);
      if (FAILED(hr)) return hr;
      const size_t usable = cur_len > 0 ? cur_len : max_len;
      mirrored = MirrorContiguousBuffer(raw, usable, subtype,
                                        static_cast<int>(width),
                                        static_cast<int>(height), stride);
      buffer->Unlock();
      if (!mirrored) return E_FAIL;
    }

    if (pOutputSamples[0].pSample) {
      // Caller supplied an output sample despite PROVIDES_SAMPLES: copy into it.
      ComPtr<IMFMediaBuffer> dst_buf;
      hr = pOutputSamples[0].pSample->ConvertToContiguousBuffer(&dst_buf);
      if (FAILED(hr)) return hr;
      BYTE* src_bytes = nullptr;
      BYTE* dst_bytes = nullptr;
      DWORD src_len = 0, dst_max = 0;
      hr = buffer->Lock(&src_bytes, nullptr, &src_len);
      if (FAILED(hr)) return hr;
      hr = dst_buf->Lock(&dst_bytes, &dst_max, nullptr);
      if (FAILED(hr)) {
        buffer->Unlock();
        return hr;
      }
      if (dst_max < src_len) {
        dst_buf->Unlock();
        buffer->Unlock();
        return MF_E_BUFFERTOOSMALL;
      }
      std::memcpy(dst_bytes, src_bytes, src_len);
      dst_buf->Unlock();
      buffer->Unlock();
      hr = dst_buf->SetCurrentLength(src_len);
      if (FAILED(hr)) return hr;
      LONGLONG ts = 0, dur = 0;
      if (SUCCEEDED(sample->GetSampleTime(&ts))) {
        pOutputSamples[0].pSample->SetSampleTime(ts);
      }
      if (SUCCEEDED(sample->GetSampleDuration(&dur))) {
        pOutputSamples[0].pSample->SetSampleDuration(dur);
      }
    } else {
      pOutputSamples[0].pSample = sample.Detach();
    }
    pOutputSamples[0].dwStatus = 0;
    pOutputSamples[0].pEvents = nullptr;
    return S_OK;
  }

 private:
  std::mutex mu_;
  ComPtr<IMFAttributes> attributes_;
  ComPtr<IMFMediaType> input_type_;
  ComPtr<IMFMediaType> output_type_;
  ComPtr<IMFSample> pending_sample_;
  GUID subtype_ = GUID_NULL;
  UINT32 width_ = 0;
  UINT32 height_ = 0;
  LONG stride_ = 0;
};

}  // namespace

HRESULT CreateHorizontalMirrorMft(IMFTransform** out) {
  if (!out) return E_POINTER;
  *out = nullptr;
  ComPtr<HorizontalMirrorMft> mft = Make<HorizontalMirrorMft>();
  if (!mft) return E_OUTOFMEMORY;
  HRESULT hr = mft->Init();
  if (FAILED(hr)) return hr;
  *out = mft.Detach();
  return S_OK;
}
