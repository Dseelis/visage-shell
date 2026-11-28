// Wayland gamma client for Visage Shell. Protocol signatures follow wlr-gamma-control-v1.
#define _GNU_SOURCE
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>

static const struct wl_message control_requests[] = {
    {"set_gamma", "h", NULL},
    {"destroy", "", NULL},
};
static const struct wl_message control_events[] = {
    {"gamma_size", "u", NULL},
    {"failed", "", NULL},
};
static const struct wl_interface control_interface = {
    "zwlr_gamma_control_v1", 1, 2, control_requests, 2, control_events,
};
static const struct wl_interface *manager_types[] = {&control_interface, &wl_output_interface};
static const struct wl_message manager_requests[] = {
    {"get_gamma_control", "no", manager_types},
    {"destroy", "", NULL},
};
static const struct wl_interface manager_interface = {
    "zwlr_gamma_control_manager_v1", 1, 2, manager_requests, 0, NULL,
};

struct output {
    uint32_t name;
    struct wl_output *proxy;
    struct wl_proxy *control;
    bool applied;
    struct output *next;
};

static struct output *outputs;
static struct wl_proxy *manager;
static double channel_scale[3];
static bool initialized;
static bool status_known;
static bool last_active;

static void report_status(void) {
    if (!initialized)
        return;
    bool active = false;
    for (struct output *output = outputs; output; output = output->next)
        active |= output->applied;
    if (!status_known || active != last_active) {
        puts(active ? "active" : "unavailable");
        fflush(stdout);
        status_known = true;
        last_active = active;
    }
}

static void gamma_size(void *data, struct wl_proxy *control, uint32_t size) {
    struct output *output = data;
    if (size < 2 || size > 65536)
        return;
    size_t bytes = 3 * size * sizeof(uint16_t);
    int fd = memfd_create("visage-gamma", MFD_CLOEXEC);
    if (fd < 0)
        return;
    if (ftruncate(fd, bytes) != 0) {
        close(fd);
        return;
    }
    uint16_t *ramp = mmap(NULL, bytes, PROT_WRITE, MAP_SHARED, fd, 0);
    if (ramp == MAP_FAILED) {
        close(fd);
        return;
    }
    for (unsigned int channel = 0; channel < 3; channel++) {
        for (uint32_t index = 0; index < size; index++)
            ramp[channel * size + index] = lround(65535 * channel_scale[channel] * index / (size - 1));
    }
    munmap(ramp, bytes);
    wl_proxy_marshal_flags(control, 0, NULL, 1, 0, fd);
    close(fd);
    output->applied = true;
    report_status();
}

static void drop_control(struct output *output) {
    if (output->control)
        wl_proxy_marshal_flags(output->control, 1, NULL, 1, WL_MARSHAL_FLAG_DESTROY);
    output->control = NULL;
    output->applied = false;
}

static void gamma_failed(void *data, struct wl_proxy *control) {
    (void)control;
    drop_control(data);
    report_status();
}

static const struct {
    void (*size)(void *, struct wl_proxy *, uint32_t);
    void (*failed)(void *, struct wl_proxy *);
} control_listener = {gamma_size, gamma_failed};

static void attach(struct output *output) {
    output->control = wl_proxy_marshal_flags(manager, 0, &control_interface, 1, 0, NULL, output->proxy);
    if (output->control)
        wl_proxy_add_listener(output->control, (void (**)(void))&control_listener, output);
}

static void registry_global(void *data, struct wl_registry *registry, uint32_t name,
                            const char *interface, uint32_t version) {
    (void)data;
    (void)version;
    if (strcmp(interface, manager_interface.name) == 0 && !manager) {
        manager = wl_registry_bind(registry, name, &manager_interface, 1);
        for (struct output *output = outputs; output; output = output->next)
            attach(output);
    } else if (strcmp(interface, wl_output_interface.name) == 0) {
        struct output *output = calloc(1, sizeof(*output));
        if (!output)
            return;
        output->name = name;
        output->proxy = wl_registry_bind(registry, name, &wl_output_interface, 1);
        output->next = outputs;
        outputs = output;
        if (manager)
            attach(output);
    }
}

static void registry_remove(void *data, struct wl_registry *registry, uint32_t name) {
    (void)data;
    (void)registry;
    struct output **link = &outputs;
    while (*link && (*link)->name != name)
        link = &(*link)->next;
    if (*link) {
        struct output *output = *link;
        *link = output->next;
        drop_control(output);
        wl_output_destroy(output->proxy);
        free(output);
        report_status();
    }
}

int main(int argc, char **argv) {
    char *end = NULL;
    long kelvin = argc == 2 ? strtol(argv[1], &end, 10) : 0;
    if (!end || *end || kelvin < 2000 || kelvin > 6500)
        return 2;

    // Approximate white-point RGB from the requested color temperature.
    double temperature = kelvin / 100.0;
    channel_scale[0] = 1.0;
    channel_scale[1] = fmin(1, fmax(0, (99.4708 * log(temperature) - 161.1196) / 255));
    channel_scale[2] = fmin(1, fmax(0, (138.5177 * log(temperature - 10) - 305.0448) / 255));

    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fputs("Cannot connect to Wayland\n", stderr);
        return 1;
    }

    const struct wl_registry_listener listener = {registry_global, registry_remove};
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &listener, NULL);
    if (wl_display_roundtrip(display) < 0 || !manager ||
        wl_display_roundtrip(display) < 0 || wl_display_roundtrip(display) < 0) {
        fputs("Wayland gamma control is unavailable\n", stderr);
        wl_display_disconnect(display);
        return 1;
    }

    initialized = true;
    report_status();
    while (wl_display_dispatch(display) >= 0) {}
    wl_display_disconnect(display);
    return 1;
}
