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
#include "../core/qrcodegen.h"
static const char *join_qr(const char *text) {   // one line of 0 and 1 per row
  static uint8_t qr[qrcodegen_BUFFER_LEN_MAX], tmp[qrcodegen_BUFFER_LEN_MAX];
  static char out[178 * 178];
  int x, y, n = 0, size;
  out[0] = 0;
  if (!qrcodegen_encodeText(text, tmp, qr, qrcodegen_Ecc_MEDIUM, qrcodegen_VERSION_MIN, qrcodegen_VERSION_MAX, qrcodegen_Mask_AUTO, true)) return out;
  size = qrcodegen_getSize(qr);
  for (y = 0; y < size; y++) {
    for (x = 0; x < size; x++) out[n++] = qrcodegen_getModule(qr, x, y) ? '1' : '0';
    out[n++] = '\n';
  }
  out[n] = 0;
  return out;
}

EXPORT("qr") const char *web_qr(void) { return join_qr(request); }   /* the text is in buffer() */
