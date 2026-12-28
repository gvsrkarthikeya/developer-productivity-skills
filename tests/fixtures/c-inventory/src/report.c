#include "inventory.h"

#include <stddef.h>
#include <string.h>

enum column_kind { COL_TEXT, COL_INT, COL_PRICE };

struct column {
    const char *name;
    const char *head_fmt;
    const char *cell_fmt;
    size_t offset;
    enum column_kind kind;
};

#define COLUMN(field, kind, head_fmt, cell_fmt) \
    { #field, head_fmt, cell_fmt, offsetof(struct inv_item, field), kind }

static const struct column columns[] = {
    COLUMN(sku, COL_TEXT, "%-12s", "%-12s"),
    COLUMN(name, COL_TEXT, "%-31s", "%-31s"),
    COLUMN(qty, COL_INT, "%6s", "%6d"),
    COLUMN(price_cents, COL_PRICE, "%11s", "%11s"),
};

#define NCOLUMNS (sizeof columns / sizeof columns[0])
#define MAX_SELECTED 8

static const struct column *lookup(const char *name, size_t len)
{
    size_t i;

    for (i = 0; i < NCOLUMNS; i++)
        if (strlen(columns[i].name) == len &&
            strncmp(columns[i].name, name, len) == 0)
            return &columns[i];
    return NULL;
}

static void print_cell(FILE *out, const struct column *col,
                       const struct inv_item *it)
{
    const char *base = (const char *)it + col->offset;

    switch (col->kind) {
    case COL_TEXT:
        fprintf(out, col->cell_fmt, base);
        break;
    case COL_INT:
        fprintf(out, col->cell_fmt, *(const int *)(const void *)base);
        break;
    case COL_PRICE:
        fprintf(out, col->cell_fmt,
                inv_format_price(*(const unsigned *)(const void *)base));
        break;
    }
}

int inv_report(const struct inventory *inv, FILE *out, const char *spec)
{
    const struct column *selected[MAX_SELECTED];
    const struct inv_item *it;
    size_t n = 0, i, len;
    const char *p = spec;

    while (*p != '\0') {
        len = strcspn(p, ",");
        if (n == MAX_SELECTED || (selected[n] = lookup(p, len)) == NULL)
            return INV_EINVAL;
        n++;
        p += len;
        if (*p == ',')
            p++;
    }
    if (n == 0)
        return INV_EINVAL;

    for (i = 0; i < n; i++) {
        if (i > 0)
            fputc(' ', out);
        fprintf(out, selected[i]->head_fmt, selected[i]->name);
    }
    fputc('\n', out);
    for (it = inv_first(inv); it != NULL; it = it->next) {
        for (i = 0; i < n; i++) {
            if (i > 0)
                fputc(' ', out);
            print_cell(out, selected[i], it);
        }
        fputc('\n', out);
    }
    return INV_OK;
}
