/* A second session on the seat, for the seat test. It waits to be brought to
 * the front (the desktop does that with Ctrl+Alt+F<n>), stays there for the
 * number of seconds given as the only argument, and then leaves, which hands
 * the seat back to the desktop. */
#include <libseat.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

static int front;

static void enable(struct libseat *seat, void *data)
{
    (void)seat;
    (void)data;
    front = 1;
}

static void disable(struct libseat *seat, void *data)
{
    (void)data;
    front = 0;
    libseat_disable_seat(seat);
}

int main(int argc, char *argv[])
{
    static const struct libseat_seat_listener listener = {enable, disable};
    struct libseat *seat = libseat_open_seat(&listener, NULL);
    if (!seat) {
        perror("other-session: libseat_open_seat");
        return 1;
    }
    printf("other-session: waiting\n");
    fflush(stdout);
    while (!front) {
        if (libseat_dispatch(seat, -1) < 0) {
            perror("other-session: libseat_dispatch");
            return 1;
        }
    }
    printf("other-session: in front\n");
    fflush(stdout);
    sleep(argc > 1 ? (unsigned)atoi(argv[1]) : 3);
    libseat_close_seat(seat);
    printf("other-session: left\n");
    return 0;
}
