#pragma once

#include <mftransform.h>

// Creates an in-process synchronous Media Foundation Transform that mirrors
// uncompressed video frames horizontally without requiring D3D11 or the
// system VideoProcessorMFT activation path.
HRESULT CreateHorizontalMirrorMft(IMFTransform** out);
