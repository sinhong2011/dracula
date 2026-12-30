// cc -std=c11 -Wall -Wextra -Werror tools/linux_font_test.c pkg/dracula/font_linux.c -o /tmp/linux-font-test $(pkg-config --cflags --libs fontconfig)
#include <fontconfig/fontconfig.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

uint32_t dracula_linux_font(uint32_t lang, uint8_t *out, size_t cap);

#define CHECK(test) do { if (!(test)) { \
    fprintf(stderr, "Linux font check failed on line %d: %s\n", __LINE__, #test); return 1; \
} } while (0)

// A private Fontconfig database exercises the lookup independently of any
// particular font vendor, locale, installed fonts or writable cache.
static FcBool add_face(FcFontSet *fonts, const char *family, FcBool chinese) {
    FcPattern *face = FcPatternCreate();
    FcCharSet *chars = FcCharSetCreate();
    if (!face || !chars) return FcFalse;
    FcCharSetAddChar(chars, 'A');
    if (chinese) {
        const FcChar32 sample[] = {0x4e2d, 0x6587, 0x8a08, 0x6578, 0x5668, 0x9ad4, 0x8ba1, 0x6570, 0x4f53};
        for (size_t i = 0; i < sizeof sample / sizeof sample[0]; ++i) FcCharSetAddChar(chars, sample[i]);
    }
    FcBool ok = FcPatternAddString(face, FC_FAMILY, (const FcChar8 *)family) &&
                FcPatternAddCharSet(face, FC_CHARSET, chars) && FcFontSetAdd(fonts, face);
    FcCharSetDestroy(chars);
    if (!ok) FcPatternDestroy(face);
    return ok;
}

static int matches(uint32_t lang, const char *family) {
    uint8_t bytes[256];
    memset(bytes, 0xab, sizeof bytes);
    size_t len = strlen(family);
    return len < sizeof bytes &&
           dracula_linux_font(lang, bytes, len - 1) == 0 && bytes[0] == 0xab &&
           dracula_linux_font(lang, bytes, len) == len &&
           !memcmp(bytes, family, len) && bytes[len] == 0xab;
}

int main(void) {
    for (uint32_t lang = 1; lang <= 2; ++lang) {
        uint8_t name[256];
        uint32_t n = dracula_linux_font(lang, name, sizeof name);
        printf("System %s: %.*s\n", lang == 1 ? "zh-Hant" : "zh-Hans", (int)n, name);
    }
    FcConfig *config = FcConfigCreate();
    CHECK(config && FcConfigParseAndLoadFromMemory(config, (const FcChar8 *)"<fontconfig/>", FcTrue));
    CHECK(FcConfigBuildFonts(config) && FcConfigSetCurrent(config));
    FcFontSet *fonts = FcConfigGetFonts(config, FcSetSystem);
    CHECK(fonts && !fonts->nfont);
    uint8_t out[64] = {0};
    CHECK(!dracula_linux_font(1, out, sizeof out));
    CHECK(add_face(fonts, "Latin", FcFalse));
    CHECK(!dracula_linux_font(2, out, sizeof out));
    CHECK(add_face(fonts, "測試 JP", FcTrue));
    CHECK(matches(1, "測試 JP") && matches(2, "測試 JP"));
    CHECK(add_face(fonts, "測試 SC", FcTrue) && add_face(fonts, "測試 TC", FcTrue));
    CHECK(matches(1, "測試 TC") && matches(2, "測試 SC"));
    CHECK(!dracula_linux_font(0, out, sizeof out) && !dracula_linux_font(3, out, sizeof out));
    CHECK(!dracula_linux_font(1, NULL, sizeof out) && !dracula_linux_font(2, out, 0));
    FcConfigDestroy(config);
    FcFini();
    puts("Fontconfig coverage, localized variants and UTF-8 buffer checks passed.");
    return 0;
}
