// A minimal engine double; launch coordination still uses real GTK and D-Bus.
#pragma once
#include <gtk/gtk.h>
typedef GObject FlDartProject;
typedef GtkWidget FlView;
typedef GtkWidget FlPluginRegistry;
G_DEFINE_AUTOPTR_CLEANUP_FUNC(FlDartProject, g_object_unref)
#define FL_PLUGIN_REGISTRY(view) (view)
FlDartProject* fl_dart_project_new();
void fl_dart_project_set_dart_entrypoint_arguments(FlDartProject*, char**);
FlView* fl_view_new(FlDartProject*);
