/*
 * spokenly-toast: lightweight, non-focusable, click-through bottom-center
 * wlr-layer-shell pill that displays a brief status hint right where Spokenly's
 * small voice floating window sits, then auto-fades and exits.
 *
 * Usage: spokenly-toast [MESSAGE] [DURATION_MS]
 */

#include <cairo.h>
#include <gtk/gtk.h>
#include <gtk-layer-shell.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct {
    GtkWidget *window;
    double opacity;
    int fade_steps_left;
} ToastState;

static void write_pid_and_replace_previous(void) {
    const char *runtime_dir = getenv("XDG_RUNTIME_DIR");
    if (!runtime_dir || !runtime_dir[0])
        runtime_dir = "/tmp";

    char pid_path[256];
    snprintf(pid_path, sizeof(pid_path), "%s/spokenly-toast.pid", runtime_dir);

    FILE *f = fopen(pid_path, "r");
    if (f) {
        long old_pid = 0;
        if (fscanf(f, "%ld", &old_pid) == 1 && old_pid > 1 && old_pid != (long)getpid()) {
            kill((pid_t)old_pid, SIGTERM);
        }
        fclose(f);
    }

    f = fopen(pid_path, "w");
    if (f) {
        fprintf(f, "%ld\n", (long)getpid());
        fclose(f);
    }
}

static gboolean on_draw_transparent(GtkWidget *widget, cairo_t *cr, gpointer user_data) {
    (void)widget;
    (void)user_data;
    cairo_save(cr);
    cairo_set_source_rgba(cr, 0.0, 0.0, 0.0, 0.0);
    cairo_set_operator(cr, CAIRO_OPERATOR_SOURCE);
    cairo_paint(cr);
    cairo_restore(cr);
    return FALSE;
}

static void on_realize(GtkWidget *widget, gpointer user_data) {
    (void)user_data;
    GdkWindow *gdk_win = gtk_widget_get_window(widget);
    if (gdk_win) {
        /* Empty input region makes the pill 100% click-through. */
        cairo_region_t *empty = cairo_region_create();
        gdk_window_input_shape_combine_region(gdk_win, empty, 0, 0);
        cairo_region_destroy(empty);
    }
}

static gboolean on_fade_tick(gpointer user_data) {
    ToastState *st = (ToastState *)user_data;
    if (st->fade_steps_left <= 0) {
        gtk_main_quit();
        return G_SOURCE_REMOVE;
    }
    st->fade_steps_left--;
    st->opacity = (double)st->fade_steps_left / 8.0;
    gtk_widget_set_opacity(st->window, st->opacity);
    return G_SOURCE_CONTINUE;
}

static gboolean on_hold_done(gpointer user_data) {
    ToastState *st = (ToastState *)user_data;
    st->fade_steps_left = 8;
    /* ~160ms smooth fade-out (8 steps * 20ms) */
    g_timeout_add(20, on_fade_tick, st);
    return G_SOURCE_REMOVE;
}

int main(int argc, char **argv) {
    const char *message = (argc >= 2 && argv[1][0]) ? argv[1] : "未检测到语音";
    int duration_ms = 800;

    const char *env_ms = getenv("SPOKENLY_TOAST_MS");
    if (env_ms && env_ms[0]) {
        int v = atoi(env_ms);
        if (v >= 200 && v <= 5000)
            duration_ms = v;
    }
    if (argc >= 3 && argv[2][0]) {
        int v = atoi(argv[2]);
        if (v >= 200 && v <= 5000)
            duration_ms = v;
    }

    int bottom_margin = 28;
    const char *env_margin = getenv("SPOKENLY_TOAST_MARGIN");
    if (env_margin && env_margin[0]) {
        int m = atoi(env_margin);
        if (m >= 0 && m <= 400)
            bottom_margin = m;
    }

    write_pid_and_replace_previous();

    gtk_init(&argc, &argv);

    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_decorated(GTK_WINDOW(win), FALSE);
    gtk_window_set_resizable(GTK_WINDOW(win), FALSE);
    gtk_window_set_accept_focus(GTK_WINDOW(win), FALSE);
    gtk_widget_set_app_paintable(win, TRUE);

    GdkScreen *screen = gtk_widget_get_screen(win);
    GdkVisual *visual = gdk_screen_get_rgba_visual(screen);
    if (visual) {
        gtk_widget_set_visual(win, visual);
    }

    gtk_layer_init_for_window(GTK_WINDOW(win));
    gtk_layer_set_namespace(GTK_WINDOW(win), "spokenly-toast");
    gtk_layer_set_layer(GTK_WINDOW(win), GTK_LAYER_SHELL_LAYER_OVERLAY);
    gtk_layer_set_keyboard_mode(GTK_WINDOW(win), GTK_LAYER_SHELL_KEYBOARD_MODE_NONE);
    gtk_layer_set_anchor(GTK_WINDOW(win), GTK_LAYER_SHELL_EDGE_BOTTOM, TRUE);
    gtk_layer_set_margin(GTK_WINDOW(win), GTK_LAYER_SHELL_EDGE_BOTTOM, bottom_margin);
    gtk_layer_set_exclusive_zone(GTK_WINDOW(win), -1);

    GtkWidget *box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    gtk_widget_set_name(box, "pill");

    GtkWidget *label = gtk_label_new(message);
    gtk_widget_set_name(label, "pill-label");
    gtk_box_pack_start(GTK_BOX(box), label, FALSE, FALSE, 0);
    gtk_container_add(GTK_CONTAINER(win), box);

    GtkCssProvider *css = gtk_css_provider_new();
    const char *style =
        "window { background-color: transparent; }\n"
        "#pill {\n"
        "  background-color: rgba(24, 24, 28, 0.84);\n"
        "  border: 1px solid rgba(255, 255, 255, 0.12);\n"
        "  border-radius: 999px;\n"
        "  padding: 5px 14px;\n"
        "}\n"
        "#pill-label {\n"
        "  color: rgba(235, 235, 240, 0.82);\n"
        "  font-size: 12px;\n"
        "  font-weight: 500;\n"
        "}\n";
    gtk_css_provider_load_from_data(css, style, -1, NULL);
    gtk_style_context_add_provider_for_screen(
        screen, GTK_STYLE_PROVIDER(css), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    g_object_unref(css);

    g_signal_connect(win, "draw", G_CALLBACK(on_draw_transparent), NULL);
    g_signal_connect(win, "realize", G_CALLBACK(on_realize), NULL);

    ToastState st = {
        .window = win,
        .opacity = 1.0,
        .fade_steps_left = 0,
    };

    int hold_ms = duration_ms - 160;
    if (hold_ms < 100)
        hold_ms = 100;
    g_timeout_add((guint)hold_ms, on_hold_done, &st);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
