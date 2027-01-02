// Real XAML controls inside hidden HWNDs. Build instructions in sdk/winui/BUILD.md.
#include "../sdk/winui/adapter.cpp"
#include <objbase.h>
#include <cassert>
#include <winrt/Microsoft.UI.Xaml.Automation.Peers.h>
#include <winrt/Microsoft.UI.Xaml.Automation.Provider.h>

static unsigned wakes;
static void fake_wake() { ++wakes; }

static void pump() {
    for (int i = 0; i < 24; ++i) {
        MSG msg;
        while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
            TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
        Sleep(5);
    }
}

static HWND window() {
    auto hwnd = CreateWindowExW(0, L"STATIC", L"Dracula WinUI Test", WS_OVERLAPPEDWINDOW,
        0, 0, 720, 1080, nullptr, nullptr, GetModuleHandle(nullptr), nullptr);
    assert(hwnd && available(hwnd));
    return hwnd;
}

static void expect(HWND hwnd, uint32_t slot, uint32_t value) {
    assert(pop(hwnd) == ((uint64_t(slot) << 32) | value));
    assert(!pop(hwnd));
}

static bool submit(HWND hwnd, uint32_t slot, uint32_t kind, uint32_t state,
                   char const* text, float y, float height, char const* note = "",
                   char const* detail = "", float crop = 0) {
    DraculaWinItem item{slot, kind, state, (const uint8_t*)text, (const uint8_t*)detail, (const uint8_t*)note,
        strlen(text), strlen(detail), strlen(note), 10, y, 298, height, 10, y + crop, 298, height - crop};
    return place(hwnd, &item);
}

static void render(HWND hwnd, Theme const& theme, uint32_t day, uint32_t selected, float crop = 0,
                   bool modal = false) {
    assert(begin(hwnd, &theme));
    if (modal) assert(block(hwnd, 0, 0, 320, 680));
    // Non-terminated glyph slices must reach WinRT as individual HSTRINGs.
    assert(submit(hwnd, 1, Sidebar, selected, "Schedule\nConversation\nReview\nSearch",
                  10, 164, "\uE823\uE8F2\uE8A5\uE721", "0\n0\n1\n0"));
    assert(submit(hwnd, 2, Calendar, day, "Calendar", 180, 366, "", "02508901440789", crop));
    assert(submit(hwnd, 3, Button, 1, "Dark", 550, 36));
    assert(submit(hwnd, 4, Agenda, 0, "午餐", 590, 64, "12:30", "1 小時"));
    assert(finish(hwnd));
    pump();
    assert(!pop(hwnd));
}

int main() {
    _set_error_mode(_OUT_TO_STDERR);
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    check_hresult(CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE));
    assert(!dracula_winui_connect(0, fake_wake));
    assert(!dracula_winui_connect(1, fake_wake)); // Pre-overlay adapter
    assert(!dracula_winui_connect(DRACULA_WINUI_ABI, nullptr));
    assert(dracula_winui_connect(DRACULA_WINUI_ABI, fake_wake));
    assert(!available(nullptr));
    auto hwnd = window();
    Theme theme{0, 0x6344bf, 0x19191c, 0x63636b, 0xffffff, 0xf5f5f6, 0xececee, 0xffffff, 0, 1.0f};
    render(hwnd, theme, 20261014, 0);
    auto& slots = frames().at(hwnd).slots;
    assert(slots.size() == 4);
    auto calendar = slots.at(2)->child;
    auto navigation = slots.at(1)->child;
    for (auto& [id, island] : slots) {
        assert(GetParent(island->child) == hwnd);
        assert(std::abs(island->control.ActualWidth() - 298) < 1.0);
    }
    auto review = slots.at(1)->control.as<controls::ListView>().Items().GetAt(2).as<controls::ListViewItem>();
    assert(Automation::AutomationProperties::GetName(review) == L"Review, 1");
    auto cal = slots.at(2)->control.as<controls::CalendarView>();
    auto root = Media::VisualTreeHelper::GetChild(cal, 0).as<FrameworkElement>();
    auto names = root.FindName(L"WeekDayNames").as<controls::Panel>();
    assert(names.Children().Size() == 7);
    for (auto day : names.Children()) {
        assert(day.as<controls::TextBlock>().TextWrapping() == TextWrapping::NoWrap);
    }

    slots.at(1)->control.as<controls::ListView>().SelectedIndex(1);
    pump();
    expect(hwnd, 1, 1);
    slots.at(2)->control.as<controls::CalendarView>().SelectedDates().SetAt(0, date_time(20261015));
    pump();
    expect(hwnd, 2, 20261015);
    for (auto id : {3, 4}) {
        Automation::Peers::ButtonAutomationPeer(slots.at(id)->control.as<controls::Button>()).Invoke();
        pump();
        expect(hwnd, id, 1);
    }
    assert(wakes >= 4);
    // Open a dismiss backdrop with a pending action. Keep the four live
    // controls visible, but suppress both queued input and UIA activations.
    render(hwnd, theme, 20261015, 1);
    slots.at(3)->notify(1);
    slots.at(1)->control.as<controls::ListView>().SelectedIndex(2);
    pump();
    render(hwnd, theme, 20261015, 1, 0, true);
    assert(slots.at(1)->control.as<controls::ListView>().SelectedIndex() == 1);
    assert(slots.at(1)->child == navigation && slots.at(2)->child == calendar);
    for (auto& [id, island] : slots) {
        assert(island->blocked && !IsWindowEnabled(island->child));
        assert(!island->control.IsHitTestVisible());
        assert(SendMessageW(island->child, WM_NCHITTEST, 0, 0) == HTTRANSPARENT);
    }
    slots.at(1)->control.as<controls::ListView>().SelectedIndex(2);
    Automation::Peers::ButtonAutomationPeer(slots.at(4)->control.as<controls::Button>()).Invoke();
    pump();
    assert(!pop(hwnd));
    render(hwnd, theme, 20261015, 1, 18);
    assert(slots.at(1)->control.as<controls::ListView>().SelectedIndex() == 1);
    for (auto& [id, island] : slots) {
        assert(!island->blocked && IsWindowEnabled(island->child) && island->control.IsHitTestVisible());
    }
    Automation::Peers::ButtonAutomationPeer(slots.at(4)->control.as<controls::Button>()).Invoke();
    pump();
    expect(hwnd, 4, 1);
    assert(slots.at(2)->child == calendar);
    HRGN region = CreateRectRgn(0, 0, 0, 0);
    assert(GetWindowRgn(calendar, region) == SIMPLEREGION);
    assert(!PtInRegion(region, 10, 1) && PtInRegion(region, 10, 80));
    DeleteObject(region);
    slots.at(2)->control.as<controls::CalendarView>().SelectedDates().Clear();
    pump();
    render(hwnd, theme, 20261015, 1);
    assert(slots.at(2)->control.as<controls::CalendarView>().SelectedDates().Size() == 1);
    theme.language = 1;
    theme.dark = 1;
    render(hwnd, theme, 20261015, 1);
    assert(slots.at(1)->child == navigation);
    assert(slots.at(2)->child != calendar);
    assert(slots.at(2)->control.Language() == L"zh-Hant");
    assert(date_number(slots.at(2)->control.as<controls::CalendarView>().SelectedDates().GetAt(0)) == 20261015);

    auto other = window();
    theme.scale = 1.25f;
    assert(begin(other, &theme));
    assert(submit(other, 3, Button, 2, "Disabled", 10, 36));
    assert(!submit(other, 3, Button, 0, "Duplicate", 50, 36));
    assert(finish(other));
    pump();
    auto& button = frames().at(other).slots.at(3);
    assert(!button->control.IsEnabled());
    assert(std::abs(button->control.XamlRoot().RasterizationScale() - GetDpiForWindow(other) / 96.0 * theme.scale) < 0.01);
    button->notify(1);
    assert(!pop(other));
    // A scoped interactive overlay must not consume the rest of the
    // underlying control. Hit tests use physical screen coordinates.
    assert(begin(other, &theme));
    assert(block(other, 10, 10, 50.5f, 36));
    assert(submit(other, 3, Button, 0, "Enabled", 10, 36));
    assert(finish(other));
    pump();
    assert(!button->blocked && IsWindowEnabled(button->child));
    auto hit = [&](int x) {
        POINT point{x, 10};
        assert(ClientToScreen(button->child, &point));
        return SendMessageW(button->child, WM_NCHITTEST, 0, MAKELPARAM(point.x, point.y));
    };
    assert(hit(4) == HTTRANSPARENT && hit(180) != HTTRANSPARENT);
    assert(begin(other, &theme));
    assert(submit(other, 3, Button, 0, "Enabled", 10, 36));
    assert(finish(other));
    assert(hit(4) != HTTRANSPARENT);
    slots.at(4)->notify(1);
    assert(!pop(other));
    assert(begin(hwnd, &theme) && finish(hwnd));
    assert(slots.empty() && !pop(hwnd));
    clear(hwnd);
    assert(frames().size() == 1);
    DestroyWindow(hwnd);
    DestroyWindow(other);
    assert(frames().empty());
    puts("PASS WinUI 3 islands, input, model sync, clipping, locale, DPI, disabled state and teardown");
    return 0;
}
