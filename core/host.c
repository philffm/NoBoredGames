/* What both apps need besides the games server itself: the join code and the host screen.
   The server is games.c, compiled with -Dmain=games_main. */
#include <stdio.h>
#include <string.h>
#include "host.h"
#include "hosthtml.h"
#include "qrcodegen.h"

const char *host_html(void) { return HOSTHTML; }
const char *host_bar(void) { return HOSTBAR; }
const char *host_stations(void) { return STATIONS; }

const char *host_qr(const char *text) {   // one line of 0 and 1 per row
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

#ifdef HOST_EXECUTABLE   /* Android: the server runs as its own process; "qr TEXT" prints a code instead */
int main(int argc, char **argv) {
  if (argc > 2 && !strcmp(argv[1], "qr")) { fputs(host_qr(argv[2]), stdout); return 0; }
  return games_main(argc, argv);
}
#endif
