// Minimal zip extractor (stored + deflate, no zip64), used by the in-app game updater.
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <zlib.h>
static size_t le(const unsigned char *p, int n) { size_t v = 0; while (n--) v = v << 8 | p[n]; return v; }
// Extracts zip into dest. Returns the number of files written, -1 on any error.
static int unzip_to(const char *zip, const char *dest) {
  int fd = open(zip, O_RDONLY), files = 0; struct stat st;
  if (fd < 0 || fstat(fd, &st) || st.st_size < 22) return -1;
  size_t len = st.st_size;
  unsigned char *m = mmap(0, len, PROT_READ, MAP_PRIVATE, fd, 0); close(fd);
  if (m == MAP_FAILED) return -1;
  size_t e = len - 22;
  while (e && len - e < 66000 && le(m + e, 4) != 0x06054b50) e--;
  if (le(m + e, 4) != 0x06054b50) goto fail;
  size_t count = le(m + e + 10, 2), c = le(m + e + 16, 4);
  for (size_t i = 0; i < count; i++) {
    if (c + 46 > len || le(m + c, 4) != 0x02014b50) goto fail;
    size_t method = le(m + c + 10, 2), csize = le(m + c + 20, 4), usize = le(m + c + 24, 4), nl = le(m + c + 28, 2), lo = le(m + c + 42, 4);
    if (c + 46 + nl > len || lo + 30 > len) goto fail;
    char path[2048];
    int n = snprintf(path, sizeof path, "%s/%.*s", dest, (int)nl, (const char *)m + c + 46);
    if (n >= (int)sizeof path || strstr(path, "/../")) goto fail;
    c += 46 + nl + le(m + c + 30, 2) + le(m + c + 32, 2);
    for (char *s = strchr(path + 1, '/'); s; s = strchr(s + 1, '/')) { *s = 0; mkdir(path, 0755); *s = '/'; }
    if (path[n - 1] == '/') continue;
    size_t d = lo + 30 + le(m + lo + 26, 2) + le(m + lo + 28, 2);
    if (d + csize > len) goto fail;
    unsigned char *out = malloc(usize ? usize : 1);
    int good = out && method == 0 && csize == usize;
    if (good) memcpy(out, m + d, usize);
    else if (out && method == 8) {
      z_stream z = {0}; z.next_in = m + d; z.avail_in = csize; z.next_out = out; z.avail_out = usize;
      if (inflateInit2(&z, -MAX_WBITS) == Z_OK) { good = inflate(&z, Z_FINISH) == Z_STREAM_END && z.total_out == usize; inflateEnd(&z); }
    }
    FILE *f = good ? fopen(path, "wb") : 0;
    good = f && fwrite(out, 1, usize, f) == usize;
    if (f && fclose(f)) good = 0;
    free(out);
    if (!good) goto fail;
    files++;
  }
  munmap(m, len); return files;
fail:
  munmap(m, len); return -1;
}

// Official delta format (tools/android_delta.py): rebuilds the new zip from the old one. 0 on success.
static size_t be(const unsigned char *p, int n) { size_t v = 0; for (int i = 0; i < n; i++) v = v << 8 | p[i]; return v; }
static int apply_delta(const char *delta, const char *base, const char *out) {
  gzFile g = gzopen(delta, "rb"); FILE *b = fopen(base, "rb"), *o = fopen(out, "wb");
  unsigned char h[88], op, r[12], *buf = malloc(1 << 20); int rc = -1;
  if (!g || !b || !o || !buf || gzread(g, h, 88) != 88 || memcmp(h, "YGODLT01", 8)) goto end;
  while (gzread(g, &op, 1) == 1) {
    if (op == 2) { rc = 0; break; }
    if (op > 1 || gzread(g, r, op ? 4 : 12) != (op ? 4 : 12)) break;
    size_t len = op ? be(r, 4) : be(r + 8, 4);
    if (!op && fseeko(b, be(r, 8), SEEK_SET)) break;
    while (len) {
      unsigned n = len > 1 << 20 ? 1 << 20 : len;
      if (op ? gzread(g, buf, n) != (int)n : fread(buf, 1, n, b) != n) goto end;
      if (fwrite(buf, 1, n, o) != n) goto end;
      len -= n;
    }
  }
end:
  free(buf); if (g) gzclose(g); if (b) fclose(b); if (o && fclose(o)) rc = -1;
  return rc;
}
