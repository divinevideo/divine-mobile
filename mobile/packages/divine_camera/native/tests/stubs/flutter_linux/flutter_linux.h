#ifndef DIVINE_TEST_STUBS_FLUTTER_LINUX_H_
#define DIVINE_TEST_STUBS_FLUTTER_LINUX_H_

#include <gio/gio.h>
#include <glib-object.h>
#include <stddef.h>
#include <stdint.h>

G_BEGIN_DECLS

#define FL_TYPE_TEXTURE (fl_texture_get_type())
G_DECLARE_DERIVABLE_TYPE(FlTexture, fl_texture, FL, TEXTURE, GObject)
struct _FlTextureClass {
  GObjectClass parent_class;
};

#define FL_TYPE_PIXEL_BUFFER_TEXTURE (fl_pixel_buffer_texture_get_type())
G_DECLARE_DERIVABLE_TYPE(FlPixelBufferTexture, fl_pixel_buffer_texture, FL,
                         PIXEL_BUFFER_TEXTURE, FlTexture)
struct _FlPixelBufferTextureClass {
  FlTextureClass parent_class;
};

#define FL_TYPE_TEXTURE_REGISTRAR (fl_texture_registrar_get_type())
G_DECLARE_FINAL_TYPE(FlTextureRegistrar, fl_texture_registrar, FL,
                     TEXTURE_REGISTRAR, GObject)

#define FL_TYPE_METHOD_CHANNEL (fl_method_channel_get_type())
G_DECLARE_FINAL_TYPE(FlMethodChannel, fl_method_channel, FL, METHOD_CHANNEL,
                     GObject)

#define FL_TYPE_METHOD_CALL (fl_method_call_get_type())
G_DECLARE_FINAL_TYPE(FlMethodCall, fl_method_call, FL, METHOD_CALL, GObject)

typedef enum {
  FL_VALUE_TYPE_NULL,
  FL_VALUE_TYPE_INT,
  FL_VALUE_TYPE_FLOAT,
  FL_VALUE_TYPE_STRING,
  FL_VALUE_TYPE_UINT8_LIST,
  FL_VALUE_TYPE_MAP,
} FlValueType;

typedef struct _FlValue FlValue;

FlValue* fl_value_new_null(void);
FlValue* fl_value_new_int(int64_t value);
FlValue* fl_value_new_float(double value);
FlValue* fl_value_new_string(const gchar* value);
FlValue* fl_value_new_uint8_list(const uint8_t* data, size_t data_length);
FlValue* fl_value_new_map(void);
void fl_value_set_string_take(FlValue* map, const gchar* key, FlValue* value);
FlValue* fl_value_lookup_string(FlValue* map, const gchar* key);
FlValueType fl_value_get_type(FlValue* value);
const gchar* fl_value_get_string(FlValue* value);
void fl_value_unref(FlValue* value);
G_DEFINE_AUTOPTR_CLEANUP_FUNC(FlValue, fl_value_unref)

gboolean fl_texture_registrar_register_texture(FlTextureRegistrar* registrar,
                                               FlTexture* texture);
gboolean fl_texture_registrar_unregister_texture(FlTextureRegistrar* registrar,
                                                 FlTexture* texture);
gboolean fl_texture_registrar_mark_texture_frame_available(
    FlTextureRegistrar* registrar, FlTexture* texture);
int64_t fl_texture_get_id(FlTexture* texture);

FlValue* fl_method_call_get_args(FlMethodCall* method_call);
gboolean fl_method_call_respond_success(FlMethodCall* method_call,
                                        FlValue* result, GError** error);
gboolean fl_method_call_respond_error(FlMethodCall* method_call,
                                      const gchar* code, const gchar* message,
                                      FlValue* details, GError** error);

void fl_method_channel_invoke_method(FlMethodChannel* channel,
                                     const gchar* name, FlValue* args,
                                     GCancellable* cancellable,
                                     GAsyncReadyCallback callback,
                                     gpointer user_data);

G_END_DECLS

#endif  // DIVINE_TEST_STUBS_FLUTTER_LINUX_H_
