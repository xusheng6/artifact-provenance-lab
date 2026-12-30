#include <stdio.h>

#ifndef BUILD_SOURCE_SHA
#define BUILD_SOURCE_SHA "unknown"
#endif
#ifndef BUILD_INPUT_LABEL
#define BUILD_INPUT_LABEL "unknown"
#endif

int main(void) {
    puts("provenance-demo 1.1");
    printf("compiled_source_sha=%s\n", BUILD_SOURCE_SHA);
    printf("build_input_label=%s\n", BUILD_INPUT_LABEL);
    return 0;
}
