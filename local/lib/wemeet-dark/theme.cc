// Wemeet 3.26.10.401 Linux x86-64. Only select the bundled night palette.
#include <dlfcn.h>

namespace wemeet_common::utils {
int GetAppThemeType() { return 2; }
}

namespace nxui {
struct Theme { static void SetDarkMode(bool); };
void Theme::SetDarkMode(bool) {
    static auto set = reinterpret_cast<void (*)(bool)>(
        dlsym(RTLD_NEXT, "_ZN4nxui5Theme11SetDarkModeEb"));
    if (set) set(true);
}
}

namespace framework {
struct ResourceThemeColorManager { void SetDarkMode(bool); };
void ResourceThemeColorManager::SetDarkMode(bool) {
    static auto set = reinterpret_cast<void (*)(void*, bool)>(
        dlsym(RTLD_NEXT, "_ZN9framework25ResourceThemeColorManager11SetDarkModeEb"));
    if (set) set(this, true);
}
}
