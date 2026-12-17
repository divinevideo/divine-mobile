#include "camera.h"
#include "check.h"

#include <atomic>
#include <chrono>
#include <cstring>
#include <memory>
#include <string>
#include <thread>
#include <vector>

struct _FlValue {
  FlValueType type = FL_VALUE_TYPE_NULL;
  std::string text;
  std::vector<FlValue*> children;
};

struct _FlTextureRegistrar {
  GObject parent_instance;
  std::atomic<int> frames_marked;
  int registered;
  int unregistered;
};

struct _FlMethodChannel {
  GObject parent_instance;
  bool disposed;
  int image_stream_frames;
  int late_invocations;
};

struct _FlMethodCall {
  GObject parent_instance;
  int success_count;
  int error_count;
  std::string last_error_code;
};

struct _CameraTexture {
  FlPixelBufferTexture parent_instance;
};

G_DEFINE_TYPE(FlTexture, fl_texture, G_TYPE_OBJECT)
static void fl_texture_class_init(FlTextureClass*) {}
static void fl_texture_init(FlTexture*) {}

G_DEFINE_TYPE(FlPixelBufferTexture, fl_pixel_buffer_texture, FL_TYPE_TEXTURE)
static void fl_pixel_buffer_texture_class_init(FlPixelBufferTextureClass*) {}
static void fl_pixel_buffer_texture_init(FlPixelBufferTexture*) {}

G_DEFINE_TYPE(FlTextureRegistrar, fl_texture_registrar, G_TYPE_OBJECT)
static void fl_texture_registrar_class_init(FlTextureRegistrarClass*) {}
static void fl_texture_registrar_init(FlTextureRegistrar* self) {
  new (&self->frames_marked) std::atomic<int>(0);
  self->registered = 0;
  self->unregistered = 0;
}

G_DEFINE_TYPE(FlMethodChannel, fl_method_channel, G_TYPE_OBJECT)
static void fl_method_channel_class_init(FlMethodChannelClass*) {}
static void fl_method_channel_init(FlMethodChannel* self) {
  self->disposed = false;
  self->image_stream_frames = 0;
  self->late_invocations = 0;
}

G_DEFINE_TYPE(FlMethodCall, fl_method_call, G_TYPE_OBJECT)
static void fl_method_call_finalize(GObject* object) {
  auto* self = FL_METHOD_CALL(object);
  self->last_error_code.~basic_string();
  G_OBJECT_CLASS(fl_method_call_parent_class)->finalize(object);
}
static void fl_method_call_class_init(FlMethodCallClass* klass) {
  G_OBJECT_CLASS(klass)->finalize = fl_method_call_finalize;
}
static void fl_method_call_init(FlMethodCall* self) {
  self->success_count = 0;
  self->error_count = 0;
  new (&self->last_error_code) std::string();
}

G_DEFINE_TYPE(CameraTexture, camera_texture, FL_TYPE_PIXEL_BUFFER_TEXTURE)
static void camera_texture_class_init(CameraTextureClass*) {}
static void camera_texture_init(CameraTexture*) {}

CameraTexture* camera_texture_new(void) {
  return CAMERA_TEXTURE(g_object_new(CAMERA_TEXTURE_TYPE, nullptr));
}

void camera_texture_update(CameraTexture*, const uint8_t*, uint32_t, uint32_t) {
}

FlTexture* camera_texture_as_fl_texture(CameraTexture* self) {
  return FL_TEXTURE(self);
}

bool DeviceEnumerator::SupportsMjpeg(const std::string&, int, int) {
  return false;
}

FlValue* fl_value_new_null(void) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_NULL;
  return value;
}

FlValue* fl_value_new_int(int64_t) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_INT;
  return value;
}

FlValue* fl_value_new_float(double) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_FLOAT;
  return value;
}

FlValue* fl_value_new_string(const gchar* text) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_STRING;
  if (text) value->text = text;
  return value;
}

FlValue* fl_value_new_uint8_list(const uint8_t*, size_t) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_UINT8_LIST;
  return value;
}

FlValue* fl_value_new_map(void) {
  auto* value = new _FlValue();
  value->type = FL_VALUE_TYPE_MAP;
  return value;
}

void fl_value_set_string_take(FlValue* map, const gchar*, FlValue* value) {
  if (map && value) {
    map->children.push_back(value);
  } else {
    fl_value_unref(value);
  }
}

FlValue* fl_value_lookup_string(FlValue*, const gchar*) { return nullptr; }

FlValueType fl_value_get_type(FlValue* value) {
  return value ? value->type : FL_VALUE_TYPE_NULL;
}

const gchar* fl_value_get_string(FlValue* value) {
  return value ? value->text.c_str() : nullptr;
}

void fl_value_unref(FlValue* value) {
  if (!value) return;
  for (FlValue* child : value->children) {
    fl_value_unref(child);
  }
  delete value;
}

gboolean fl_texture_registrar_register_texture(FlTextureRegistrar* registrar,
                                               FlTexture*) {
  ++registrar->registered;
  return TRUE;
}

gboolean fl_texture_registrar_unregister_texture(FlTextureRegistrar* registrar,
                                                 FlTexture*) {
  ++registrar->unregistered;
  return TRUE;
}

gboolean fl_texture_registrar_mark_texture_frame_available(
    FlTextureRegistrar* registrar, FlTexture*) {
  registrar->frames_marked.fetch_add(1);
  return TRUE;
}

int64_t fl_texture_get_id(FlTexture* texture) {
  return reinterpret_cast<int64_t>(texture);
}

FlValue* fl_method_call_get_args(FlMethodCall*) { return nullptr; }

gboolean fl_method_call_respond_success(FlMethodCall* method_call, FlValue*,
                                        GError**) {
  ++method_call->success_count;
  return TRUE;
}

gboolean fl_method_call_respond_error(FlMethodCall* method_call,
                                      const gchar* code, const gchar*,
                                      FlValue*, GError**) {
  ++method_call->error_count;
  method_call->last_error_code = code ? code : "";
  return TRUE;
}

void fl_method_channel_invoke_method(FlMethodChannel* channel,
                                     const gchar* name, FlValue*,
                                     GCancellable*, GAsyncReadyCallback,
                                     gpointer) {
  if (channel->disposed) {
    ++channel->late_invocations;
  }
  if (name && std::strcmp(name, "imageStreamFrame") == 0) {
    ++channel->image_stream_frames;
  }
}

namespace {

bool WaitForFrames(FlTextureRegistrar* registrar, int target) {
  const auto deadline =
      std::chrono::steady_clock::now() + std::chrono::seconds(10);
  while (registrar->frames_marked.load() < target) {
    if (std::chrono::steady_clock::now() >= deadline) return false;
    std::this_thread::sleep_for(std::chrono::milliseconds(5));
  }
  return true;
}

CameraConfig SyntheticConfig() {
  CameraConfig config{};
  config.backend = CameraBackend::kSynthetic;
  config.device_path = "synthetic";
  config.resolution_preset = 0;
  config.enable_audio = false;
  config.mirror_output = false;
  config.target_width = 160;
  config.target_height = 120;
  config.target_fps = 30;
  config.target_bitrate = 500000;
  return config;
}

void DrainMainLoop() {
  while (g_main_context_iteration(nullptr, FALSE)) {
  }
}

}  // namespace

int main(int argc, char** argv) {
  gst_init(&argc, &argv);

  // Case 1: Dispose() while first-frame init and imageStreamFrame callbacks are
  // queued on the default GLib main loop (without DisposeAsync ordering them).
  {
    auto* registrar = FL_TEXTURE_REGISTRAR(
        g_object_new(FL_TYPE_TEXTURE_REGISTRAR, nullptr));
    auto* channel =
        FL_METHOD_CHANNEL(g_object_new(FL_TYPE_METHOD_CHANNEL, nullptr));
    auto* init_call =
        FL_METHOD_CALL(g_object_new(FL_TYPE_METHOD_CALL, nullptr));

    auto camera =
        std::make_unique<Camera>(1, registrar, channel, SyntheticConfig());
    CHECK(camera->RegisterTexture() > 0);
    camera->StartImageStream();
    camera->Initialize(init_call);

    // Waiting for >=2 samples without pumping the main loop ensures frame 1's
    // OnNewSample has already queued both RespondToPendingInit and
    // imageStreamFrame idle callbacks.
    CHECK(WaitForFrames(registrar, 2));

    camera->Dispose();
    camera.reset();
    channel->disposed = true;

    CHECK(init_call->error_count == 1);
    CHECK(init_call->success_count == 0);

    // Pumping the main loop after destruction must retire every queued callback
    // without touching the destroyed Camera or disposed channel.
    DrainMainLoop();

    CHECK(channel->late_invocations == 0);
    CHECK(channel->image_stream_frames == 0);
    CHECK(init_call->success_count == 0);
    CHECK(init_call->error_count == 1);
    CHECK(registrar->registered == 1);
    CHECK(registrar->unregistered == 1);

    g_object_unref(init_call);
    g_object_unref(channel);
    g_object_unref(registrar);
  }

  // Case 2: Dispose() on a running camera with queued imageStreamFrame
  // callbacks on the default GLib main loop.
  {
    auto* registrar = FL_TEXTURE_REGISTRAR(
        g_object_new(FL_TYPE_TEXTURE_REGISTRAR, nullptr));
    auto* channel =
        FL_METHOD_CHANNEL(g_object_new(FL_TYPE_METHOD_CHANNEL, nullptr));
    auto* init_call =
        FL_METHOD_CALL(g_object_new(FL_TYPE_METHOD_CALL, nullptr));

    auto camera =
        std::make_unique<Camera>(2, registrar, channel, SyntheticConfig());
    CHECK(camera->RegisterTexture() > 0);
    camera->Initialize(init_call);

    const auto deadline =
        std::chrono::steady_clock::now() + std::chrono::seconds(10);
    while (init_call->success_count == 0 &&
           std::chrono::steady_clock::now() < deadline) {
      g_main_context_iteration(nullptr, FALSE);
      std::this_thread::sleep_for(std::chrono::milliseconds(5));
    }
    CHECK(init_call->success_count == 1);
    CHECK(init_call->error_count == 0);

    registrar->frames_marked.store(0);
    camera->StartImageStream();
    CHECK(WaitForFrames(registrar, 2));

    camera->Dispose();
    camera.reset();
    channel->disposed = true;

    DrainMainLoop();

    CHECK(channel->late_invocations == 0);
    CHECK(channel->image_stream_frames == 0);
    CHECK(registrar->registered == 1);
    CHECK(registrar->unregistered == 1);

    g_object_unref(init_call);
    g_object_unref(channel);
    g_object_unref(registrar);
  }

  CHECK(Camera::ActiveBusWatchesForTest() == 0);
  return FinishTests("linux camera callback retirement after dispose");
}
