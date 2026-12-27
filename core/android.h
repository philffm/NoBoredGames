/* Android lets apps call accept4 but not accept (seccomp): without this the server dies on its first guest. */
#define _GNU_SOURCE
#include <sys/socket.h>
#define accept(a, b, c) accept4(a, b, c, SOCK_CLOEXEC)   /* with no flag musl would call accept after all */
