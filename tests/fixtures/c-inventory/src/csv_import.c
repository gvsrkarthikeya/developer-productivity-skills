#include "inventory.h"

#include <errno.h>
#include <limits.h>
#include <stdlib.h>
#include <string.h>

#define LINE_MAX_LEN 128

/* Copies the next comma-separated field into dst, which holds at most max
 * characters, and moves *cursor past the comma. */
static int next_field(const char **cursor, char *dst, size_t max)
{
    const char *start = *cursor;
    size_t len = strcspn(start, ",");

    if (len > max)
        return INV_ERANGE;
    memcpy(dst, start, len);
    dst[len] = '\0';
    *cursor = start[len] == ',' ? start + len + 1 : start + len;
    return INV_OK;
}

static int parse_long(const char *text, long min, long max, long *out)
{
    char *end;
    long value;

    errno = 0;
    value = strtol(text, &end, 10);
    if (end == text || *end != '\0' || errno == ERANGE)
        return INV_EINVAL;
    if (value < min || value > max)
        return INV_ERANGE;
    *out = value;
    return INV_OK;
}

static int import_line(struct inventory *inv, const char *line)
{
    char name[INV_NAME_LEN + 1];
    char sku[INV_SKU_LEN];
    char number[16];
    const char *p = line;
    long qty, price;
    int rc;

    if ((rc = next_field(&p, sku, INV_SKU_LEN)) != INV_OK)
        return rc;
    if ((rc = next_field(&p, name, INV_NAME_LEN)) != INV_OK)
        return rc;
    if ((rc = next_field(&p, number, sizeof number - 1)) != INV_OK)
        return rc;
    if ((rc = parse_long(number, 0, INT_MAX, &qty)) != INV_OK)
        return rc;
    if ((rc = next_field(&p, number, sizeof number - 1)) != INV_OK)
        return rc;
    if ((rc = parse_long(number, 0, INT_MAX, &price)) != INV_OK)
        return rc;
    if (*p != '\0')
        return INV_EINVAL;
    return inv_add(inv, sku, name, (int)qty, (unsigned)price);
}

int inv_import_csv(struct inventory *inv, FILE *in, int *bad_line)
{
    char line[LINE_MAX_LEN];
    int lineno = 0;
    int rc;

    *bad_line = 0;
    while (fgets(line, sizeof line, in) != NULL) {
        lineno++;
        line[strcspn(line, "\r\n")] = '\0';
        if (lineno == 1 || line[0] == '\0')
            continue;
        rc = import_line(inv, line);
        if (rc != INV_OK) {
            *bad_line = lineno;
            return rc;
        }
    }
    return INV_OK;
}
