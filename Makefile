CC ?= cc
CFLAGS ?= -O2 -Wall -Wextra -Werror
SOURCE_SHA ?= $(shell git rev-parse HEAD)
INPUT_LABEL ?= local

.PHONY: all clean
all: dist/provenance-demo

dist/provenance-demo: src/provenance_demo.c
	mkdir -p dist
	$(CC) $(CFLAGS) -DBUILD_SOURCE_SHA='"$(SOURCE_SHA)"' -DBUILD_INPUT_LABEL='"$(INPUT_LABEL)"' -o $@ $<

clean:
	rm -rf dist
