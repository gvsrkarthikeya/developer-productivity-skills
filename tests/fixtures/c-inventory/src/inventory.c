#include "inventory.h"

#include <stdlib.h>
#include <string.h>

struct inventory {
    struct inv_item *head;
    size_t count;
};

static struct inv_item **find_link(struct inventory *inv, const char *sku)
{
    struct inv_item **link = &inv->head;

    while (*link != NULL) {
        if (strcmp((*link)->sku, sku) == 0)
            return link;
        link = &(*link)->next;
    }
    return NULL;
}

struct inventory *inv_create(void)
{
    return calloc(1, sizeof(struct inventory));
}

void inv_destroy(struct inventory *inv)
{
    struct inv_item *it, *next;

    if (inv == NULL)
        return;
    for (it = inv->head; it != NULL; it = next) {
        next = it->next;
        free(it);
    }
    free(inv);
}

int inv_add(struct inventory *inv, const char *sku, const char *name,
            int qty, unsigned price_cents)
{
    size_t sku_len, name_len;
    struct inv_item **link;
    struct inv_item *it;

    if (inv == NULL || sku == NULL || name == NULL)
        return INV_EINVAL;
    sku_len = strlen(sku);
    name_len = strlen(name);
    if (sku_len == 0 || sku_len > INV_SKU_LEN || name_len > INV_NAME_LEN)
        return INV_ERANGE;
    if (qty < 0)
        return INV_EINVAL;
    for (link = &inv->head; *link != NULL; link = &(*link)->next)
        if (strcmp((*link)->sku, sku) == 0)
            return INV_EEXIST;

    it = calloc(1, sizeof *it);
    if (it == NULL)
        return INV_ENOMEM;
    memcpy(it->sku, sku, sku_len + 1);
    memcpy(it->name, name, name_len + 1);
    it->qty = qty;
    it->price_cents = price_cents;
    *link = it;
    inv->count++;
    return INV_OK;
}

const struct inv_item *inv_find(const struct inventory *inv, const char *sku)
{
    struct inv_item **link = find_link((struct inventory *)inv, sku);

    return link != NULL ? *link : NULL;
}

int inv_adjust(struct inventory *inv, const char *sku, int delta)
{
    struct inv_item **link = find_link(inv, sku);

    if (link == NULL)
        return INV_ENOTFOUND;
    (*link)->qty += delta;
    return INV_OK;
}

size_t inv_count(const struct inventory *inv)
{
    return inv->count;
}

const struct inv_item *inv_first(const struct inventory *inv)
{
    return inv->head;
}

const struct inv_item **inv_low_stock(const struct inventory *inv,
                                      int threshold, size_t *count)
{
    const struct inv_item **out;
    const struct inv_item *it;
    size_t n = 0;

    *count = 0;
    for (it = inv->head; it != NULL; it = it->next)
        if (it->qty <= threshold)
            n++;
    if (n == 0)
        return NULL;
    out = malloc(n * sizeof *out);
    if (out == NULL)
        return NULL;
    for (it = inv->head; it != NULL; it = it->next)
        if (it->qty <= threshold)
            out[(*count)++] = it;
    return out;
}

const char *inv_strerror(int status)
{
    switch (status) {
    case INV_OK: return "ok";
    case INV_ENOMEM: return "out of memory";
    case INV_EINVAL: return "invalid argument";
    case INV_EEXIST: return "SKU already exists";
    case INV_ENOTFOUND: return "SKU not found";
    case INV_ERANGE: return "value too long or out of range";
    default: return "unknown error";
    }
}

const char *inv_format_price(unsigned cents)
{
    static char buf[24];

    snprintf(buf, sizeof buf, "%u.%02u", cents / 100, cents % 100);
    return buf;
}
