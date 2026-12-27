/* No sockets in a browser: the few names games.c uses, so that it compiles unchanged. web/server.c gives them bodies. */
#ifndef WEB_NET_H
#define WEB_NET_H
#include <stddef.h>
#include <stdint.h>
#include <sys/types.h>
typedef unsigned socklen_t;
struct in_addr { uint32_t s_addr; };
struct sockaddr { unsigned short sa_family; char sa_data[14]; };
struct sockaddr_in { unsigned short sin_family, sin_port; struct in_addr sin_addr; };
#define AF_INET 2
#define SOCK_STREAM 1
#define SOL_SOCKET 1
#define SO_REUSEADDR 2
#define SO_SNDTIMEO 21
#define MSG_NOSIGNAL 0
#define INADDR_ANY 0u
#define INADDR_LOOPBACK 0x7f000001u
#define htons(x) (x)
#define htonl(x) (x)
static inline int socket(int a, int b, int c) { (void)a; (void)b; (void)c; return -1; }
static inline int bind(int s, const struct sockaddr *a, socklen_t n) { (void)s; (void)a; (void)n; return -1; }
static inline int listen(int s, int n) { (void)s; (void)n; return -1; }
static inline int accept(int s, struct sockaddr *a, socklen_t *n) { (void)s; (void)a; (void)n; return -1; }
static inline int setsockopt(int s, int l, int o, const void *v, socklen_t n) { (void)s; (void)l; (void)o; (void)v; (void)n; return 0; }
static inline ssize_t recv(int s, void *b, size_t n, int f) { (void)s; (void)b; (void)n; (void)f; return -1; }
ssize_t send(int s, const void *b, size_t n, int f);
#endif
