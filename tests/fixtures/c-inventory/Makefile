CFLAGS ?= -std=c11 -Wall -Wextra -O1 -g
CPPFLAGS += -Iinclude
BUILD := build

LIB_SRCS := src/inventory.c src/csv_import.c src/report.c src/reorder.c
LIB_OBJS := $(LIB_SRCS:src/%.c=$(BUILD)/%.o)
TESTS := test_inventory test_import test_report

.PHONY: all test clean

all: $(BUILD)/inv-cli

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: src/%.c include/inventory.h | $(BUILD)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

$(BUILD)/libinventory.a: $(LIB_OBJS)
	$(AR) rcs $@ $^

$(BUILD)/inv-cli: $(BUILD)/cli.o $(BUILD)/libinventory.a
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $^

$(BUILD)/test_%: tests/test_%.c tests/check.h $(BUILD)/libinventory.a
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) -o $@ $< $(BUILD)/libinventory.a

test: $(TESTS:%=$(BUILD)/%)
	@for t in $(TESTS); do ./$(BUILD)/$$t || exit 1; done

clean:
	rm -rf $(BUILD)
