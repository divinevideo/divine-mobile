// Records only synthetic launch events, never application credentials.
#include <flutter_linux/flutter_linux.h>
#include <glib/gstdio.h>
#include <stdio.h>

static void record(const char* kind, const char* value = "") {
  FILE* file = fopen(g_getenv("DIVINE_LAUNCH_TEST_LOG"), "a");
  g_assert_nonnull(file);
  fprintf(file, "%s|%s\n", kind, value);
  fclose(file);
}

FlDartProject* fl_dart_project_new() {
  return G_OBJECT(g_object_new(G_TYPE_OBJECT, nullptr));
}
void fl_dart_project_set_dart_entrypoint_arguments(FlDartProject*, char**) {}
FlView* fl_view_new(FlDartProject*) {
  record("engine");
  return gtk_drawing_area_new();
}

// gtk 2.1.0 forwards this exact signal/argument vector on gtk/application to
// app_links_linux. Observe that native handoff without starting a Dart engine.
static gint command_line(GApplication*, GApplicationCommandLine* line, gpointer) {
  g_auto(GStrv) args = g_application_command_line_get_arguments(line, nullptr);
  record("command-line", args[1] == nullptr ? "" : args[1]);
  return 0;
}
static gboolean finish_when_requested(gpointer application) {
  if (!g_file_test(g_getenv("DIVINE_LAUNCH_TEST_QUIT"), G_FILE_TEST_EXISTS)) {
    return G_SOURCE_CONTINUE;
  }
  g_application_quit(G_APPLICATION(application));
  return G_SOURCE_REMOVE;
}
void fl_register_plugins(FlPluginRegistry*) {
  GApplication* application = g_application_get_default();
  g_signal_connect(application, "command-line", G_CALLBACK(command_line), nullptr);
  g_timeout_add(10, finish_when_requested, application);
}

// The production runner really presents the existing GTK window on activation.
extern "C" void __real_gtk_window_present(GtkWindow*);
extern "C" void __wrap_gtk_window_present(GtkWindow* window) {
  record("present");
  __real_gtk_window_present(window);
}
