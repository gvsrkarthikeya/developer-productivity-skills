/*
 * inventory.h - stock list for a small warehouse.
 *
 * An inventory holds items keyed by SKU. None of the functions take a lock:
 * an inventory must not be used from more than one thread at a time unless
 * the caller serializes access.
 */
#ifndef INVENTORY_H
#define INVENTORY_H

#include <stddef.h>
#include <stdio.h>

#define INV_SKU_LEN 12  /* longest SKU, in characters */
#define INV_NAME_LEN 31 /* longest item name, in characters */

/* Status codes. Functions that return int return INV_OK or a negative code. */
enum inv_status {
    INV_OK = 0,
    INV_ENOMEM = -1,    /* allocation failed */
    INV_EINVAL = -2,    /* bad argument or malformed input */
    INV_EEXIST = -3,    /* SKU already present */
    INV_ENOTFOUND = -4, /* SKU not present */
    INV_ERANGE = -5     /* value too long or out of range */
};

struct inv_item {
    char sku[INV_SKU_LEN + 1];
    char name[INV_NAME_LEN + 1];
    int qty;               /* units on hand; negative while backordered */
    unsigned price_cents;
    struct inv_item *next; /* internal list link */
};

struct inventory;

/* Returns a new empty inventory, or NULL if memory runs out.
 * Release it with inv_destroy. */
struct inventory *inv_create(void);

/* Frees the inventory and every item in it. NULL is allowed. */
void inv_destroy(struct inventory *inv);

/* Adds an item. sku must be 1..INV_SKU_LEN characters and name at most
 * INV_NAME_LEN characters (INV_ERANGE otherwise); qty must not be negative
 * (INV_EINVAL). The strings are copied. */
int inv_add(struct inventory *inv, const char *sku, const char *name,
            int qty, unsigned price_cents);

/* Returns the item with this SKU, or NULL. The item belongs to the
 * inventory: do not free it. It stays valid until the inventory is
 * destroyed. */
const struct inv_item *inv_find(const struct inventory *inv, const char *sku);

/* Adds delta (which may be negative) to the item's quantity. */
int inv_adjust(struct inventory *inv, const char *sku, int delta);

/* Number of items. */
size_t inv_count(const struct inventory *inv);

/* Returns the first item in the order they were added, or NULL when the
 * inventory is empty. Follow item->next for the rest. */
const struct inv_item *inv_first(const struct inventory *inv);

/* Returns a newly allocated array of the items whose qty is at or below
 * threshold and stores its length in *count. The caller frees the array
 * with free() but not the items in it. Returns NULL with *count = 0 when
 * nothing matches or memory runs out. */
const struct inv_item **inv_low_stock(const struct inventory *inv,
                                      int threshold, size_t *count);

/* Reads "sku,name,qty,price_cents" lines (after one header line) and adds
 * each item. Stops at the first bad line: returns its status and stores the
 * 1-based line number in *bad_line. Items added before it are kept. */
int inv_import_csv(struct inventory *inv, FILE *in, int *bad_line);

/* Writes a table of the named columns (comma-separated, for example
 * "sku,name,qty") to out. INV_EINVAL for an unknown column name. */
int inv_report(const struct inventory *inv, FILE *out, const char *columns);

struct inv_reorder_policy {
    int reorder_point; /* reorder when qty is at or below this */
    int target;        /* stock level to order up to */
    int pack_size;     /* orders are whole packs */
    int max_order;     /* never order more units than this */
};

/* Units to order for this item under the policy (0 when none are needed),
 * or INV_EINVAL if pack_size is not positive. */
int inv_reorder_qty(const struct inv_item *item,
                    const struct inv_reorder_policy *policy);

/* Returns a static string describing a status code. Do not free it. */
const char *inv_strerror(int status);

/* Formats cents as "12.34" in a static buffer that the next call
 * overwrites. Do not free it. */
const char *inv_format_price(unsigned cents);

#endif
