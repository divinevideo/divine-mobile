#include "media_common.h"
#include <gst/tag/tag.h>
#include <cmath>
#include <cstring>
#include <limits>

namespace divine_media {
JsonNode* member(JsonObject* object, const char* name) {
  return json_object_has_member(object, name)
      ? json_object_get_member(object, name) : nullptr;
}
bool absent(JsonNode* node) { return !node || JSON_NODE_HOLDS_NULL(node); }
JsonObject* object(JsonNode* node) {
  if (!node || !JSON_NODE_HOLDS_OBJECT(node)) throw Failure{"request"};
  return json_node_get_object(node);
}
std::string text(JsonNode* node) {
  if (!node || json_node_get_value_type(node) != G_TYPE_STRING) {
    throw Failure{"request"};
  }
  return json_node_get_string(node);
}
double number(JsonNode* node, double fallback) {
  if (absent(node)) return fallback;
  const auto type = json_node_get_value_type(node);
  if (type != G_TYPE_INT64 && type != G_TYPE_DOUBLE) throw Failure{"request"};
  const double value = json_node_get_double(node);
  if (!std::isfinite(value)) throw Failure{"request"};
  return value;
}
bool boolean(JsonNode* node, bool fallback) {
  if (absent(node)) return fallback;
  if (json_node_get_value_type(node) != G_TYPE_BOOLEAN) throw Failure{"request"};
  return json_node_get_boolean(node);
}

// Until a field is implemented it must be rejected, never silently dropped.
// The Dart adapter remains unregistered while this primitive is expanded to
// cover the existing editor contract.
void validate_fields(JsonObject* value, const char* const* supported,
                     const char* const* empty_arrays,
                     const char* const* null_fields) {
  GList* names = json_object_get_members(value);
  for (GList* entry = names; entry; entry = entry->next) {
    const char* name = static_cast<const char*>(entry->data);
    auto listed = [name](const char* const* list) {
      for (; *list; ++list) if (std::string(name) == *list) return true;
      return false;
    };
    JsonNode* node = member(value, name);
    bool valid = listed(supported);
    if (listed(null_fields)) valid = absent(node);
    if (listed(empty_arrays)) {
      valid = absent(node) || (JSON_NODE_HOLDS_ARRAY(node) &&
          json_array_get_length(json_node_get_array(node)) == 0);
    }
    if (!valid) {
      g_list_free(names);
      throw Failure{"unsupported"};
    }
  }
  g_list_free(names);
}

namespace {
bool is_decoder_bin_name(const char* name) {
  static constexpr const char* kAllowedBins[] = {
      "decodebin",
      "decodebin3",
      "uridecodebin",
      "uridecodebin3",
  };
  for (const char* allowed : kAllowedBins) {
    if (std::strcmp(name, allowed) == 0) return true;
  }
  return false;
}

bool is_allowed_decoder_media_type(const char* media_type) {
  static constexpr const char* kAllowedMediaTypes[] = {
      "video/x-h264",
      "video/x-h265",
      "video/x-vp8",
      "video/x-vp9",
      "video/x-av1",
      "image/jpeg",
      "image/png",
      "audio/mpeg",
      "audio/x-opus",
      "audio/x-vorbis",
      "audio/x-flac",
      "audio/x-alac",
      "audio/x-alaw",
      "audio/x-mulaw",
  };
  for (const char* allowed : kAllowedMediaTypes) {
    if (std::strcmp(media_type, allowed) == 0) return true;
  }
  return false;
}

bool decoder_factory_allowed(GstElementFactory* factory) {
  const char* name = gst_plugin_feature_get_name(GST_PLUGIN_FEATURE(factory));
  if (!name) return false;
  if (is_decoder_bin_name(name)) return true;

  const GList* templates = gst_element_factory_get_static_pad_templates(factory);
  bool has_sink = false;
  for (const GList* entry = templates; entry; entry = entry->next) {
    auto* tpl = static_cast<GstStaticPadTemplate*>(entry->data);
    if (!tpl || tpl->direction != GST_PAD_SINK) continue;
    has_sink = true;
    Caps sink_caps(gst_static_pad_template_get_caps(tpl));
    if (!sink_caps || gst_caps_is_any(sink_caps.get()) ||
        gst_caps_is_empty(sink_caps.get())) {
      return false;
    }
    const guint count = gst_caps_get_size(sink_caps.get());
    for (guint index = 0; index < count; ++index) {
      const GstStructure* structure =
          gst_caps_get_structure(sink_caps.get(), index);
      const char* media_type =
          structure ? gst_structure_get_name(structure) : nullptr;
      if (!media_type || !is_allowed_decoder_media_type(media_type)) {
        return false;
      }
    }
  }
  return has_sink;
}
}  // namespace

void restrict_decoders() {
  // Mirror select_encoders: this helper's registry is isolated from the
  // Flutter process, so demote exotic or unneeded codec decoders to
  // GST_RANK_NONE before discovery, frame extraction, or rendering.
  GList* factories = gst_element_factory_list_get_elements(
      GST_ELEMENT_FACTORY_TYPE_DECODER, GST_RANK_NONE);
  for (GList* item = factories; item; item = item->next) {
    auto* factory = GST_ELEMENT_FACTORY(item->data);
    if (!decoder_factory_allowed(factory)) {
      gst_plugin_feature_set_rank(GST_PLUGIN_FEATURE(factory), GST_RANK_NONE);
    }
  }
  gst_plugin_feature_list_free(factories);
}

std::string file_uri(const fs::path& path) {
  const auto utf8 = path.u8string();
  gchar* uri = g_filename_to_uri(utf8.c_str(), nullptr, nullptr);
  if (!uri) throw Failure{"input"};
  const std::string result(uri);
  g_free(uri);
  return result;
}

int display_rotation(GstDiscovererVideoInfo* video) {
  int rotation = 0;
  const GstTagList* tags = gst_discoverer_stream_info_get_tags(GST_DISCOVERER_STREAM_INFO(video));
  gchar* orientation = nullptr;
  if (tags && gst_tag_list_get_string(tags, GST_TAG_IMAGE_ORIENTATION, &orientation)) {
    const std::string value(orientation);
    if (value == "rotate-90" || value == "flip-rotate-90") rotation = 90;
    if (value == "rotate-180" || value == "flip-rotate-180") rotation = 180;
    if (value == "rotate-270" || value == "flip-rotate-270") rotation = 270;
    g_free(orientation);
  }
  return rotation;
}

DisplayGeometry display_geometry(GstDiscovererVideoInfo* video) {
  const auto coded_width = gst_discoverer_video_info_get_width(video);
  const auto coded_height = gst_discoverer_video_info_get_height(video);
  const auto par_numerator = gst_discoverer_video_info_get_par_num(video);
  const auto par_denominator = gst_discoverer_video_info_get_par_denom(video);
  if (coded_width == 0 || coded_height == 0 || par_numerator == 0 || par_denominator == 0) {
    throw Failure{"decoder"};
  }
  // Normalize the coded raster to square pixels before applying orientation.
  // Coded dimensions alone squeeze anamorphic sources in every editor view.
  const auto normalized_width = gst_util_uint64_scale_round(
      coded_width, par_numerator, par_denominator);
  if (normalized_width == 0 || normalized_width > std::numeric_limits<guint>::max()) {
    throw Failure{"unsupported"};
  }
  DisplayGeometry geometry{static_cast<guint>(normalized_width), coded_height,
      display_rotation(video)};
  if (geometry.rotation == 90 || geometry.rotation == 270) {
    std::swap(geometry.width, geometry.height);
  }
  return geometry;
}

}  // namespace divine_media
