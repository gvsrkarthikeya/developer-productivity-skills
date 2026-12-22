#include "inventory.h"

#include <stdlib.h>
#include <string.h>

#define DEFAULT_CONFIG "config/inventory.conf"

struct settings {
    char report_columns[64];
    struct inv_reorder_policy policy;
};

static char *trim(char *s)
{
    char *end;

    while (*s == ' ' || *s == '\t')
        s++;
    end = s + strlen(s);
    while (end > s && (end[-1] == ' ' || end[-1] == '\t' ||
                       end[-1] == '\n' || end[-1] == '\r'))
        *--end = '\0';
    return s;
}

static int load_settings(const char *path, struct settings *st)
{
    char line[256];
    FILE *f = fopen(path, "r");

    if (f == NULL)
        return -1;
    while (fgets(line, sizeof line, f) != NULL) {
        char *eq = strchr(line, '=');
        char *key, *value;

        if (line[0] == '#' || eq == NULL)
            continue;
        *eq = '\0';
        key = trim(line);
        value = trim(eq + 1);
        if (strcmp(key, "report_columns") == 0)
            snprintf(st->report_columns, sizeof st->report_columns, "%s", value);
        else if (strcmp(key, "low_stock_threshold") == 0)
            st->policy.reorder_point = atoi(value);
        else if (strcmp(key, "reorder_target") == 0)
            st->policy.target = atoi(value);
        else if (strcmp(key, "pack_size") == 0)
            st->policy.pack_size = atoi(value);
        else if (strcmp(key, "max_order") == 0)
            st->policy.max_order = atoi(value);
    }
    fclose(f);
    return 0;
}

static int load_stock(struct inventory *inv, const char *path)
{
    int bad_line, rc;
    FILE *f = fopen(path, "r");

    if (f == NULL) {
        perror(path);
        return -1;
    }
    rc = inv_import_csv(inv, f, &bad_line);
    fclose(f);
    if (rc != INV_OK) {
        fprintf(stderr, "%s:%d: %s\n", path, bad_line, inv_strerror(rc));
        return -1;
    }
    return 0;
}

static int list_low(const struct inventory *inv, const struct settings *st)
{
    size_t count, i;
    const struct inv_item **low =
        inv_low_stock(inv, st->policy.reorder_point, &count);

    for (i = 0; i < count; i++)
        printf("%-12s %6d  order %d\n", low[i]->sku, low[i]->qty,
               inv_reorder_qty(low[i], &st->policy));
    free(low);
    return 0;
}

static int usage(void)
{
    fprintf(stderr, "usage: inv-cli [-c CONFIG] report|low STOCK.csv\n");
    return 2;
}

int main(int argc, char **argv)
{
    struct settings st = { "sku,name,qty", { 5, 20, 1, 100 } };
    const char *config = DEFAULT_CONFIG;
    struct inventory *inv;
    int argi = 1, rc;

    if (argc > 2 && strcmp(argv[1], "-c") == 0) {
        config = argv[2];
        argi = 3;
    }
    if (argc - argi != 2)
        return usage();
    if (load_settings(config, &st) != 0)
        fprintf(stderr, "warning: %s not read, using defaults\n", config);

    inv = inv_create();
    if (inv == NULL || load_stock(inv, argv[argi + 1]) != 0) {
        inv_destroy(inv);
        return 1;
    }
    if (strcmp(argv[argi], "report") == 0) {
        rc = inv_report(inv, stdout, st.report_columns);
        if (rc != INV_OK)
            fprintf(stderr, "report_columns: %s\n", inv_strerror(rc));
    } else if (strcmp(argv[argi], "low") == 0) {
        rc = list_low(inv, &st);
    } else {
        rc = usage();
    }
    inv_destroy(inv);
    return rc == INV_OK ? 0 : 1;
}
