#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <dirent.h>
#include <sys/epoll.h>
#include <linux/input.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <libevdev/libevdev.h>
#include <libevdev/libevdev-uinput.h>

/*
 * Passive evdev shim for Spokenly on Niri + xremap.
 *
 * Spokenly's Linux global hotkey thread uses rdev::grab, which calls EVIOCGRAB
 * on every /dev/input/event* device (failing with EBUSY when xremap or
 * niri-hwheel-daemon holds EVIOCGRAB) and creates uinput clones that cause
 * event loops with xremap.
 *
 * Loaded ONLY for Spokenly via SHARUN_ALLOW_LD_PRELOAD=1 + LD_PRELOAD:
 *   1. Turns libevdev_grab() into a passive no-op (zero EVIOCGRAB, zero EBUSY).
 *   2. Turns rdev's passthrough uinput creation/writes into no-ops (zero clones,
 *      zero duplicate keystrokes, zero xremap event loop).
 *   3. Leaves "Spokenly Virtual Keyboard" (created with libevdev_new(), fd < 0)
 *      100% untouched.
 *   4. Only delivers events from the "xremap" virtual keyboard to Spokenly
 *      (draining other devices quietly and suppressing EV_KEY repeats value==2).
 */

#define DUMMY_UINPUT_MAGIC 0x53504B4C55494E50ULL

struct dummy_uinput {
    uint64_t magic;
};

static int (*real_libevdev_get_fd)(const struct libevdev *) = NULL;
static const char *(*real_libevdev_get_name)(const struct libevdev *) = NULL;
static int (*real_libevdev_grab)(struct libevdev *, enum libevdev_grab_mode) = NULL;
static int (*real_libevdev_next_event)(struct libevdev *, unsigned int, struct input_event *) = NULL;
static int (*real_libevdev_has_event_pending)(struct libevdev *) = NULL;
static int (*real_libevdev_uinput_create_from_device)(const struct libevdev *, int, struct libevdev_uinput **) = NULL;
static int (*real_libevdev_uinput_write_event)(const struct libevdev_uinput *, unsigned int, unsigned int, int) = NULL;
static void (*real_libevdev_uinput_destroy)(struct libevdev_uinput *) = NULL;

static void init_syms(void) {
    if (!real_libevdev_get_fd)
        real_libevdev_get_fd = dlsym(RTLD_NEXT, "libevdev_get_fd");
    if (!real_libevdev_get_name)
        real_libevdev_get_name = dlsym(RTLD_NEXT, "libevdev_get_name");
    if (!real_libevdev_grab)
        real_libevdev_grab = dlsym(RTLD_NEXT, "libevdev_grab");
    if (!real_libevdev_next_event)
        real_libevdev_next_event = dlsym(RTLD_NEXT, "libevdev_next_event");
    if (!real_libevdev_has_event_pending)
        real_libevdev_has_event_pending = dlsym(RTLD_NEXT, "libevdev_has_event_pending");
    if (!real_libevdev_uinput_create_from_device)
        real_libevdev_uinput_create_from_device = dlsym(RTLD_NEXT, "libevdev_uinput_create_from_device");
    if (!real_libevdev_uinput_write_event)
        real_libevdev_uinput_write_event = dlsym(RTLD_NEXT, "libevdev_uinput_write_event");
    if (!real_libevdev_uinput_destroy)
        real_libevdev_uinput_destroy = dlsym(RTLD_NEXT, "libevdev_uinput_destroy");
}

static int is_opened_evdev(const struct libevdev *dev) {
    if (!dev || !real_libevdev_get_fd)
        return 0;
    return real_libevdev_get_fd(dev) >= 0;
}

static int is_allowed_source(const struct libevdev *dev) {
    if (!dev || !real_libevdev_get_name)
        return 0;
    const char *name = real_libevdev_get_name(dev);
    if (!name)
        return 0;
    if (strcmp(name, "xremap") == 0)
        return 1;
    const char *extra = getenv("SPOKENLY_PASSIVE_EXTRA_DEV");
    if (extra && extra[0] && strcmp(name, extra) == 0)
        return 1;
    return 0;
}

int libevdev_grab(struct libevdev *dev, enum libevdev_grab_mode grab) {
    init_syms();
    (void)dev;
    (void)grab;
    return 0;
}

/* A disconnected evdev fd stays readable (EPOLLHUP/ERR) forever.
 * rdev owns the fd, so leave close() to it. Only detach that dead fd
 * from epoll sets in this process, once the kernel reports ENODEV.
 * epoll_ctl ignores non-epoll fds (EINVAL) and nonmembers (ENOENT). */
static void detach_disconnected(struct libevdev *dev) {
    int saved = errno;
    int fd = real_libevdev_get_fd(dev);
    DIR *dir = opendir("/proc/self/fd");
    if (dir) {
        struct dirent *entry;
        while ((entry = readdir(dir))) {
            char *end;
            long candidate = strtol(entry->d_name, &end, 10);
            if (!*end && candidate != fd)
                epoll_ctl((int)candidate, EPOLL_CTL_DEL, fd, NULL);
        }
        closedir(dir);
    }
    errno = saved;
}

static void drain_ignored(struct libevdev *dev) {
    struct input_event tmp;
    int rc;
    do {
        rc = real_libevdev_next_event(dev, LIBEVDEV_READ_FLAG_NORMAL, &tmp);
    } while (rc >= 0);
    if (rc == -ENODEV)
        detach_disconnected(dev);
}

int libevdev_next_event(struct libevdev *dev, unsigned int flags, struct input_event *ev) {
    init_syms();
    if (!is_opened_evdev(dev)) {
        return real_libevdev_next_event(dev, flags, ev);
    }

    if (!is_allowed_source(dev)) {
        /* Drain pending events quietly so epoll stays quiescent without delivering duplicates. */
        drain_ignored(dev);
        return -EAGAIN;
    }

    for (;;) {
        int rc = real_libevdev_next_event(dev, flags, ev);
        if (rc == -ENODEV) {
            detach_disconnected(dev);
            return -EAGAIN;
        }
        if (rc < 0)
            return rc;
        /* Drop EV_KEY autorepeat (value == 2) so holding PTT never retriggers. */
        if (ev->type == EV_KEY && ev->value == 2)
            continue;
        return rc;
    }
}

int libevdev_has_event_pending(struct libevdev *dev) {
    init_syms();
    if (is_opened_evdev(dev) && !is_allowed_source(dev)) {
        drain_ignored(dev);
        return 0;
    }
    return real_libevdev_has_event_pending(dev);
}

int libevdev_uinput_create_from_device(const struct libevdev *dev, int uinput_fd,
                                       struct libevdev_uinput **uinput_dev) {
    init_syms();
    if (is_opened_evdev(dev)) {
        struct dummy_uinput *d = calloc(1, sizeof(*d));
        if (!d)
            return -ENOMEM;
        d->magic = DUMMY_UINPUT_MAGIC;
        *uinput_dev = (struct libevdev_uinput *)d;
        return 0;
    }
    return real_libevdev_uinput_create_from_device(dev, uinput_fd, uinput_dev);
}

int libevdev_uinput_write_event(const struct libevdev_uinput *uinput_dev,
                                unsigned int type, unsigned int code, int value) {
    init_syms();
    if (uinput_dev && ((const struct dummy_uinput *)uinput_dev)->magic == DUMMY_UINPUT_MAGIC) {
        return 0;
    }
    return real_libevdev_uinput_write_event(uinput_dev, type, code, value);
}

void libevdev_uinput_destroy(struct libevdev_uinput *uinput_dev) {
    init_syms();
    if (uinput_dev && ((struct dummy_uinput *)uinput_dev)->magic == DUMMY_UINPUT_MAGIC) {
        free(uinput_dev);
        return;
    }
    real_libevdev_uinput_destroy(uinput_dev);
}
