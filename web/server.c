/* The games server in a browser: games.c unchanged, with requests handed in by the page instead of sockets. */
#define NO_FORK
#include <unistd.h>
#include <stdint.h>
#define JS(name) __attribute__((import_module("js"), import_name(name)))
#define EXPORT(name) __attribute__((export_name(name)))
JS("send") void js_send(int conn, const char *p, int n);
JS("close") void js_close(int conn);
#include "net.h"
ssize_t send(int s, const void *b, size_t n, int f) { (void)f; js_send(s, b, (int)n); return (ssize_t)n; }
static int web_close(int fd) { js_close(fd); return 0; }
#define close web_close   /* games.c closes only connections with it; its files go through stdio */
#define dup(fd) (fd)
#define alarm(n) 0
#define main games_main
#include "../core/games.c"
#undef main

static char request[BUF + 1];
EXPORT("buffer") char *web_buffer(void) { return request; }
EXPORT("capacity") int web_capacity(void) { return BUF; }
EXPORT("init") void web_init(unsigned seed) {
  bk_dir = "/g"; snap_path = "/g/table";
  rnd_state = seed;
  snapshot();
}
EXPORT("request") void web_request(int conn, int n, int local) { request[n] = 0; serve(conn, request, n, local); }
EXPORT("tick") void web_tick(void) {
  int i; time_t now = time(NULL);
  if (bk_tick()) wake();
  for (i = 0; i < nwait; i++) if (now - waiting[i].t >= 25) { answer_state(waiting[i].fd, waiting[i].id); web_close(waiting[i].fd); waiting[i--] = waiting[--nwait]; }
}
#include "../core/host.h"
EXPORT("qr") const char *web_qr(void) { return host_qr(request); }   /* the text is in buffer() */
