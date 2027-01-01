#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

/*
 * Non-intrusive alert shim for Spokenly on Niri Wayland.
 *
 * When Spokenly uses a BYOK provider (such as StepFun) that returns HTTP 400
 * ("no speech found") on brief or silent recordings, Spokenly invokes
 * AlertService -> rfd::AsyncMessageDialog::show():
 *   1. gtk_message_dialog_new + gtk_message_dialog_format_secondary_text
 *   2. gtk_widget_show_all(dialog)
 *   3. g_signal_connect_data(dialog, "response", callback, ...)
 *
 * Loaded ONLY for Spokenly via SHARUN_ALLOW_LD_PRELOAD=1 + LD_PRELOAD:
 *   - Intercepts BOTH gtk_widget_show_all / gtk_widget_show (async rfd path)
 *     and gtk_dialog_run (sync path) for GtkMessageDialog instances.
 *   - If the dialog text indicates "no speech found":
 *       * Never maps/shows the modal GTK dialog (zero flash, zero focus steal).
 *       * For async dialogs, schedules g_idle_add() to emit
 *         gtk_dialog_response(dialog, GTK_RESPONSE_OK) right after rfd connects
 *         its "response" signal handler, so the Future resolves and destroys
 *         the dialog cleanly with zero leaks.
 *       * Spawns the lightweight non-focusable bottom-center overlay pill
 *         (spokenly-toast) for ~0.8s right where Spokenly's voice overlay sits.
 *   - All other real errors (auth, network, mic, etc.) pass straight through.
 */

#define GTK_RESPONSE_OK (-5)
#define HANDLED_KEY "spokenly-no-speech-handled"

static int (*real_gtk_dialog_run)(void *dialog) = NULL;
static void (*real_gtk_widget_show)(void *widget) = NULL;
static void (*real_gtk_widget_show_all)(void *widget) = NULL;
static void (*real_gtk_widget_hide)(void *widget) = NULL;
static void (*real_gtk_dialog_response)(void *dialog, int response_id) = NULL;
static unsigned long (*real_gtk_message_dialog_get_type)(void) = NULL;
static int (*real_g_type_check_instance_is_a)(void *instance, unsigned long iface_type) = NULL;
static void (*real_g_object_get)(void *object, const char *first_prop, ...) = NULL;
static void *(*real_g_object_get_data)(void *object, const char *key) = NULL;
static void (*real_g_object_set_data)(void *object, const char *key, void *data) = NULL;
static void *(*real_g_object_ref)(void *object) = NULL;
static void (*real_g_object_unref)(void *object) = NULL;
static unsigned int (*real_g_idle_add)(int (*function)(void *), void *data) = NULL;
static void (*real_g_free)(void *mem) = NULL;

static void *resolve_sym(const char *name) {
    void *sym = dlsym(RTLD_NEXT, name);
    if (!sym)
        sym = dlsym(RTLD_DEFAULT, name);
    return sym;
}

static void init_syms(void) {
    if (!real_gtk_dialog_run)
        real_gtk_dialog_run = dlsym(RTLD_NEXT, "gtk_dialog_run");
    if (!real_gtk_widget_show)
        real_gtk_widget_show = dlsym(RTLD_NEXT, "gtk_widget_show");
    if (!real_gtk_widget_show_all)
        real_gtk_widget_show_all = dlsym(RTLD_NEXT, "gtk_widget_show_all");
    if (!real_gtk_widget_hide)
        real_gtk_widget_hide = resolve_sym("gtk_widget_hide");
    if (!real_gtk_dialog_response)
        real_gtk_dialog_response = resolve_sym("gtk_dialog_response");
    if (!real_gtk_message_dialog_get_type)
        real_gtk_message_dialog_get_type = resolve_sym("gtk_message_dialog_get_type");
    if (!real_g_type_check_instance_is_a)
        real_g_type_check_instance_is_a = resolve_sym("g_type_check_instance_is_a");
    if (!real_g_object_get)
        real_g_object_get = resolve_sym("g_object_get");
    if (!real_g_object_get_data)
        real_g_object_get_data = resolve_sym("g_object_get_data");
    if (!real_g_object_set_data)
        real_g_object_set_data = resolve_sym("g_object_set_data");
    if (!real_g_object_ref)
        real_g_object_ref = resolve_sym("g_object_ref");
    if (!real_g_object_unref)
        real_g_object_unref = resolve_sym("g_object_unref");
    if (!real_g_idle_add)
        real_g_idle_add = resolve_sym("g_idle_add");
    if (!real_g_free)
        real_g_free = resolve_sym("g_free");
}

static int is_no_speech_text(const char *s) {
    if (!s || !s[0])
        return 0;
    return strcasestr(s, "no speech found") != NULL ||
           strcasestr(s, "no speech detected") != NULL ||
           strcasestr(s, "speech not found") != NULL;
}

static int is_no_speech_message_dialog(void *obj) {
    if (!obj ||
        !real_gtk_message_dialog_get_type ||
        !real_g_type_check_instance_is_a ||
        !real_g_object_get) {
        return 0;
    }

    unsigned long msg_type = real_gtk_message_dialog_get_type();
    if (!real_g_type_check_instance_is_a(obj, msg_type))
        return 0;

    char *primary = NULL;
    char *secondary = NULL;
    real_g_object_get(obj, "text", &primary, "secondary-text", &secondary, NULL);

    int matched = is_no_speech_text(primary) || is_no_speech_text(secondary);

    if (real_g_free) {
        if (primary)
            real_g_free(primary);
        if (secondary)
            real_g_free(secondary);
    }

    return matched;
}

static void spawn_toast_async(void) {
    const char *home = getenv("HOME");
    if (!home || !home[0])
        return;

    char helper_path[512];
    int n = snprintf(helper_path, sizeof(helper_path), "%s/.local/opt/spokenly/bin/spokenly-toast", home);
    if (n <= 0 || (size_t)n >= sizeof(helper_path))
        return;
    if (access(helper_path, X_OK) != 0)
        return;

    const char *dur = getenv("SPOKENLY_TOAST_MS");
    if (!dur || !dur[0])
        dur = "800";
    const char *msg = getenv("SPOKENLY_NO_SPEECH_LABEL");
    if (!msg || !msg[0])
        msg = "未检测到语音";

    pid_t pid = fork();
    if (pid < 0)
        return;

    if (pid == 0) {
        /* Double-fork so the toast helper is reparented to init (no zombies). */
        pid_t grand = fork();
        if (grand == 0) {
            int devnull = open("/dev/null", O_RDWR);
            if (devnull >= 0) {
                dup2(devnull, STDIN_FILENO);
                dup2(devnull, STDOUT_FILENO);
                dup2(devnull, STDERR_FILENO);
                if (devnull > STDERR_FILENO)
                    close(devnull);
            }

            /* Clear AppImage/sharun env vars so host GTK3 & gtk-layer-shell load cleanly. */
            unsetenv("LD_PRELOAD");
            unsetenv("LD_LIBRARY_PATH");
            unsetenv("SHARUN_DIR");
            unsetenv("SHARUN_LDNAME");
            unsetenv("SHARUN_ALLOW_LD_PRELOAD");
            unsetenv("APPDIR");
            unsetenv("SPOKENLY_COMPAT_LIBRARY_PATH");

            char *const argv[] = {
                helper_path,
                (char *)msg,
                (char *)dur,
                NULL,
            };
            execv(helper_path, argv);
            _exit(127);
        }
        _exit(0);
    }

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        break;
    }
}

static int auto_respond_idle_cb(void *data) {
    if (data && real_gtk_dialog_response) {
        real_gtk_dialog_response(data, GTK_RESPONSE_OK);
    }
    if (data && real_g_object_unref) {
        real_g_object_unref(data);
    }
    return 0; /* G_SOURCE_REMOVE */
}

static int intercept_async_show(void *widget) {
    if (!is_no_speech_message_dialog(widget))
        return 0;

    if (real_g_object_get_data && real_g_object_get_data(widget, HANDLED_KEY)) {
        return 1;
    }
    if (real_g_object_set_data) {
        real_g_object_set_data(widget, HANDLED_KEY, (void *)1);
    }

    spawn_toast_async();

    /*
     * rfd connects its "response" signal handler immediately AFTER calling
     * gtk_widget_show_all(dialog). Defer gtk_dialog_response() via g_idle_add()
     * so it fires on the next main-loop iteration after the signal is connected.
     */
    if (real_g_idle_add && real_gtk_dialog_response) {
        if (real_g_object_ref)
            real_g_object_ref(widget);
        real_g_idle_add(auto_respond_idle_cb, widget);
    }

    return 1;
}

void gtk_widget_show_all(void *widget) {
    init_syms();
    if (intercept_async_show(widget))
        return;
    if (real_gtk_widget_show_all)
        real_gtk_widget_show_all(widget);
}

void gtk_widget_show(void *widget) {
    init_syms();
    if (intercept_async_show(widget))
        return;
    if (real_gtk_widget_show)
        real_gtk_widget_show(widget);
}

int gtk_dialog_run(void *dialog) {
    init_syms();
    if (!real_gtk_dialog_run)
        return GTK_RESPONSE_OK;

    if (is_no_speech_message_dialog(dialog)) {
        if (real_gtk_widget_hide)
            real_gtk_widget_hide(dialog);
        if (!real_g_object_get_data || !real_g_object_get_data(dialog, HANDLED_KEY)) {
            if (real_g_object_set_data)
                real_g_object_set_data(dialog, HANDLED_KEY, (void *)1);
            spawn_toast_async();
        }
        return GTK_RESPONSE_OK;
    }

    return real_gtk_dialog_run(dialog);
}
