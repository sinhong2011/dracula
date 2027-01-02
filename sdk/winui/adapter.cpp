// WinUI 3 XAML Islands for a Blood-owned HWND. No second message loop.
// The DLL lives beside the application and is loaded only on Windows.
#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <appmodel.h>
#include <commctrl.h>
#include <wingdi.h>
#undef GetCurrentTime
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Graphics.h>
#include <winrt/Windows.Globalization.h>
#include <winrt/Windows.UI.h>
#include <winrt/Windows.UI.Text.h>
#include <winrt/Windows.UI.Xaml.Interop.h>
#include <winrt/Windows.System.h>
#include <winrt/Microsoft.UI.h>
#include <winrt/Microsoft.UI.Content.h>
#include <winrt/Microsoft.UI.Dispatching.h>
#include <winrt/Microsoft.UI.Windowing.h>
#include <winrt/Microsoft.UI.Xaml.h>
#include <winrt/Microsoft.UI.Xaml.Hosting.h>
#include <winrt/Microsoft.UI.Xaml.XamlTypeInfo.h>
#include <winrt/Microsoft.UI.Xaml.Automation.h>
#include <winrt/Microsoft.UI.Xaml.Controls.h>
#include <winrt/Microsoft.UI.Xaml.Controls.Primitives.h>
#include <winrt/Microsoft.UI.Xaml.Input.h>
#include <winrt/Microsoft.UI.Xaml.Media.h>
#include <winrt/Microsoft.UI.Xaml.Markup.h>
#include <winrt/Microsoft.UI.Text.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <deque>
#include <filesystem>
#include <fstream>
#include <map>
#include <memory>
#include <string>
#include <vector>
#include "../../pkg/dracula/winui_abi.h"

extern "C" IMAGE_DOS_HEADER __ImageBase;
namespace {
using namespace winrt;
using namespace Microsoft::UI::Xaml;
namespace controls = Microsoft::UI::Xaml::Controls;
namespace dispatch = Microsoft::UI::Dispatching;
namespace wf = Windows::Foundation;
using Microsoft::UI::WindowId;

static void (*wake_ui)();
static void report(char const* operation) noexcept {
    try {
        auto message = winrt::to_message();
        auto text = std::string("Dracula WinUI ") + operation + ": " + to_string(message) + "\n";
        OutputDebugStringA(text.c_str());
        if (GetEnvironmentVariableW(L"DRACULA_WINUI_TRACE", nullptr, 0)) fputs(text.c_str(), stderr);
    } catch (...) {}
}

struct IslandApplication : ApplicationT<IslandApplication, Markup::IXamlMetadataProvider> {
    XamlTypeInfo::XamlControlsXamlMetaDataProvider provider;
    Markup::IXamlType GetXamlType(Windows::UI::Xaml::Interop::TypeName const& t) { return provider.GetXamlType(t); }
    Markup::IXamlType GetXamlType(hstring const& name) { return provider.GetXamlType(name); }
    auto GetXmlnsDefinitions() { return provider.GetXmlnsDefinitions(); }
};

template<class T> T proc(HMODULE module, char const* name) {
    auto fn = module ? GetProcAddress(module, name) : nullptr;
    if (!fn) throw hresult_error(HRESULT_FROM_WIN32(ERROR_PROC_NOT_FOUND), to_hstring(name));
    return reinterpret_cast<T>(fn);
}

// The process-scoped dependency is released by Windows on exit. Use the OS
// package graph instead of searching PATH or redistributing the runtime.
void runtime_dependency() {
    auto kernel = GetModuleHandleW(L"kernelbase.dll");
    auto create = proc<decltype(&TryCreatePackageDependency)>(kernel, "TryCreatePackageDependency");
    auto add = proc<decltype(&AddPackageDependency)>(kernel, "AddPackageDependency");
    PWSTR id = nullptr;
    PACKAGEDEPENDENCY_CONTEXT dependency{};
    check_hresult(create(nullptr, L"Microsoft.WindowsAppRuntime.1.8_8wekyb3d8bbwe", PACKAGE_VERSION{},
        PackageDependencyProcessorArchitectures_X64, PackageDependencyLifetimeKind_Process, nullptr,
        CreatePackageDependencyOptions_None, &id));
    HRESULT hr = add(id, 0, AddPackageDependencyOptions_None, &dependency, nullptr);
    HeapFree(GetProcessHeap(), 0, id);
    check_hresult(hr);
}

struct Runtime {
    dispatch::DispatcherQueueController queue{nullptr};
    Hosting::WindowsXamlManager manager{nullptr};
    Application app{nullptr};
    ResourceDictionary typography{nullptr};
    HRESULT (WINAPI *idFor)(HWND, WindowId*) = nullptr;
    HRESULT (WINAPI *windowFor)(WindowId, HWND*) = nullptr;
    void init() {
        wchar_t path[32768];
        auto size = GetModuleFileNameW(reinterpret_cast<HMODULE>(&__ImageBase), path, ARRAYSIZE(path));
        if (!size || size >= ARRAYSIZE(path)) throw hresult_invalid_argument();
        std::ifstream file(std::filesystem::path(path).parent_path() / L"Dracula.Typography.xaml", std::ios::binary);
        if (!file) throw hresult_error(E_FAIL, L"Missing Dracula.Typography.xaml");
        std::string xaml(std::istreambuf_iterator<char>(file), {});
        runtime_dependency();
        if (!dispatch::DispatcherQueue::GetForCurrentThread())
            queue = dispatch::DispatcherQueueController::CreateOnCurrentThread();
        app = winrt::make<IslandApplication>();
        manager = Hosting::WindowsXamlManager::InitializeForCurrentThread();
        app.Resources().MergedDictionaries().Append(controls::XamlControlsResources());
        typography = Markup::XamlReader::Load(to_hstring(xaml)).as<ResourceDictionary>();
        auto udk = GetModuleHandleW(L"Microsoft.Internal.FrameworkUdk.dll");
        if (!udk) udk = LoadPackagedLibrary(L"Microsoft.Internal.FrameworkUdk.dll", 0);
        idFor = proc<decltype(idFor)>(udk, "Windowing_GetWindowIdFromWindow");
        windowFor = proc<decltype(windowFor)>(udk, "Windowing_GetWindowFromWindowId");
    }
    Style style(wchar_t const* key) {
        return typography.Lookup(box_value(hstring(key))).as<Style>();
    }
};

// WinUI permits one Application per process. Never destroy apartment-bound
// objects under the loader lock. Individual islands close with their HWND.
Runtime* runtime;
DWORD ui_thread;
uint32_t available(HWND parent) noexcept {
    DWORD thread = GetCurrentThreadId();
    if (!parent || GetWindowThreadProcessId(parent, nullptr) != thread) return 0;
    if (!ui_thread) {
        ui_thread = thread;
        try {
            auto setup = std::make_unique<Runtime>();
            setup->init();
            runtime = setup.release();
        } catch (...) { report("startup"); }
    }
    return ui_thread == thread && runtime != nullptr;
}

// One real DesktopWindowXamlSource per visible, stable Blood slot. XAML owns
// pointer, keyboard and automation. The model stays on the Blood side.
enum Kind : uint32_t { Sidebar = 1, Calendar, Button, Agenda };
using Theme = DraculaWinTheme;
using DateTime = wf::DateTime;
using Reason = Hosting::XamlSourceFocusNavigationReason;

Media::SolidColorBrush brush(uint32_t rgb, uint8_t alpha = 255) {
    return Media::SolidColorBrush(Windows::UI::Color{alpha, uint8_t(rgb >> 16), uint8_t(rgb >> 8), uint8_t(rgb)});
}

hstring decode(const uint8_t* data, uint64_t length) {
    if (!length) return {};
    if (!data || length > 4096 || memchr(data, 0, size_t(length))) throw hresult_invalid_argument();
    return to_hstring(std::string_view(reinterpret_cast<const char*>(data), size_t(length)));
}

controls::TextBlock label(hstring const& value, wchar_t const* style) {
    controls::TextBlock block;
    block.Style(runtime->style(style));
    block.Text(value);
    block.TextTrimming(TextTrimming::CharacterEllipsis);
    block.MaxLines(1);
    block.VerticalAlignment(VerticalAlignment::Center);
    return block;
}

// Noon in the local Gregorian calendar avoids a UTC conversion shifting the
// selected day. Keep the full date in the event, even across month boundaries.
Windows::Globalization::Calendar gregorian() {
    Windows::Globalization::Calendar cal;
    cal.ChangeCalendarSystem(Windows::Globalization::CalendarIdentifiers::Gregorian());
    cal.ChangeClock(Windows::Globalization::ClockIdentifiers::TwentyFourHour());
    return cal;
}
DateTime date_time(uint32_t date) {
    auto cal = gregorian();
    cal.Day(1);
    cal.Year(date / 10000);
    cal.Month(date / 100 % 100);
    cal.Day(date % 100);
    cal.Hour(12);
    cal.Minute(0);
    cal.Second(0);
    cal.Nanosecond(0);
    return cal.GetDateTime();
}
uint32_t date_number(DateTime date) {
    auto cal = gregorian();
    cal.SetDateTime(date);
    return cal.Year() * 10000 + cal.Month() * 100 + cal.Day();
}

struct Item {
    uint32_t kind, state;
    hstring text, detail, note;
    bool operator==(Item const&) const = default;
};

struct Frame;
LRESULT CALLBACK island_proc(HWND, UINT, WPARAM, LPARAM, UINT_PTR, DWORD_PTR);
struct Island : std::enable_shared_from_this<Island> {
    HWND parent{}, child{};
    uint32_t slot{}, language{};
    bool seen{}, updating{}, blocked{};
    uint64_t revision{};
    Item data{};
    Hosting::DesktopWindowXamlSource source{nullptr};
    controls::Control control{nullptr};
    RECT bounds{}, clip{};
    std::vector<RECT> overlaps;
    float raster{};
    uint32_t month{}, accent{};
    hstring levels;
    void density(controls::CalendarViewDayItem const& day) const {
        auto date = date_number(day.Date());
        auto index = date % 100 - 1;
        auto level = date / 100 == month && index < levels.size() ? levels[index] : L'0';
        if (level > L'0' && level <= L'9') {
            day.Background(brush(accent, uint8_t(18 + (level - L'0') * 6)));
        } else {
            day.ClearValue(controls::Control::BackgroundProperty());
        }
    }
    void refresh_days(DependencyObject const& node) const {
        // Only visit realized days when the month, levels or tint changes.
        if (auto day = node.try_as<controls::CalendarViewDayItem>()) return density(day);
        for (int i = 0, size = Media::VisualTreeHelper::GetChildrenCount(node); i < size; ++i)
            refresh_days(Media::VisualTreeHelper::GetChild(node, i));
    }
    void open(HWND hwnd, uint32_t id, uint32_t kind);
    void update(Item const& item, Theme const& theme, uint64_t rev);
    void place(DraculaWinItem const& item, float factor, float zoom);
    void guard(Frame& frame);
    void notify(uint32_t value) noexcept;
    void close() noexcept {
        updating = true;
        if (child) RemoveWindowSubclass(child, island_proc, 1);
        try { if (source) source.Close(); } catch (...) { report("close"); }
        source = nullptr;
        control = nullptr;
    }
    ~Island() { close(); }
};

struct Frame {
    Theme theme{};
    uint64_t revision{};
    std::map<uint32_t, std::shared_ptr<Island>> slots;
    std::vector<uint32_t> order;
    std::deque<uint64_t> events;
    std::vector<RECT> covers;
    bool syncing{};
    bool forget(uint32_t slot) {
        return std::erase_if(events, [slot](uint64_t e){ return uint32_t(e >> 32) == slot; }) != 0;
    }
};

// WinUI sits below Blood's overlay pass visually, but its child HWND wins
// native hit testing by default. Route covered points to the Blood parent
// on our UI thread. Do not punch holes in the child's paint region: a scrim
// must blend over live native content, including the area outside a popup.
LRESULT CALLBACK island_proc(HWND hwnd, UINT msg, WPARAM w, LPARAM l, UINT_PTR, DWORD_PTR data) {
    auto* island = reinterpret_cast<Island*>(data);
    if (msg == WM_NCHITTEST) {
        if (island->blocked) return HTTRANSPARENT;
        if (!island->overlaps.empty()) {
            POINT pt{short(LOWORD(l)), short(HIWORD(l))};
            if (!ScreenToClient(island->parent, &pt)) return HTTRANSPARENT;
            for (auto const& rect : island->overlaps)
                if (PtInRect(&rect, pt)) return HTTRANSPARENT;
        }
    }
    if (msg == WM_NCDESTROY) {
        RemoveWindowSubclass(hwnd, island_proc, 1);
        island->child = nullptr;
    }
    return DefSubclassProc(hwnd, msg, w, l);
}

void Island::guard(Frame& frame) {
    overlaps.clear();
    bool covered = false;
    for (auto const& area : frame.covers) {
        RECT part;
        if (!IntersectRect(&part, &clip, &area)) continue;
        if (EqualRect(&part, &clip)) { covered = true; break; }
        overlaps.push_back(part);
    }
    if (covered == blocked) return;
    blocked = covered;
    if (frame.forget(slot) && blocked && (data.kind == Sidebar || data.kind == Calendar)) {
        // A queued selection may already be painted. Re-apply the model now.
        revision = 0;
        update(data, frame.theme, frame.revision);
    }
    // Cancel a drag started before the overlay appeared. Never move focus
    // from an unrelated window, or re-focus the island on dismissal.
    if (blocked) {
        auto capture = GetCapture();
        if (capture && (capture == child || IsChild(child, capture))) {
            SendMessageW(capture, WM_CANCELMODE, 0, 0);
            if (GetCapture() == capture) ReleaseCapture();
        }
        auto focus = GetFocus();
        if (focus && (focus == child || IsChild(child, focus))) SetFocus(parent);
    }
    control.IsHitTestVisible(!blocked);
    EnableWindow(child, !blocked);
}

using WindowsByHandle = std::map<HWND, Frame>;
WindowsByHandle& frames() {
    static auto all = new WindowsByHandle;
    return *all;
}

void Island::notify(uint32_t value) noexcept {
    try {
        auto pos = frames().find(parent);
        if (updating || pos == frames().end() || !control || !control.IsEnabled()) return;
        if (blocked) {
            // An accessibility provider can change a selection even without
            // a pointer. Reconcile it with the model without posting a click.
            if (data.kind == Sidebar || data.kind == Calendar) {
                revision = 0;
                wake_ui();
            }
            return;
        }
        auto& f = pos->second;
        if (f.syncing || f.events.size() >= 64) return;
        f.events.push_back((uint64_t(slot) << 32) | value);
        wake_ui();
    } catch (...) { report("input"); }
}

// F6 enters from Blood. Tab across independent islands in the committed
// layout order. At either end return focus to the parent Blood window.
void navigate(HWND parent, uint32_t from, bool back) noexcept {
    try {
        auto it = frames().find(parent);
        if (it == frames().end()) return;
        auto& f = it->second;
        if (f.syncing) return;
        int count = int(f.order.size());
        int pos = from ? int(std::find(f.order.begin(), f.order.end(), from) - f.order.begin()) : (back ? count : -1);
        for (;;) {
            pos += back ? -1 : 1;
            if (pos < 0 || pos >= count) break;
            auto target = f.slots.at(f.order[pos]);
            if (target->blocked || !target->control.IsEnabled()) continue;
            auto request = Hosting::XamlSourceFocusNavigationRequest(back ? Reason::Last : Reason::First);
            if (target->source.NavigateFocus(request).WasFocusMoved()) return;
        }
        SetFocus(parent);
    } catch (...) { report("focus"); }
}

void Island::open(HWND hwnd, uint32_t id, uint32_t kind) {
    parent = hwnd;
    slot = id;
    WindowId window{};
    check_hresult(runtime->idFor(hwnd, &window));
    source = Hosting::DesktopWindowXamlSource();
    source.Initialize(window);
    check_hresult(runtime->windowFor(source.SiteBridge().WindowId(), &child));
    check_bool(SetWindowSubclass(child, island_proc, 1, reinterpret_cast<DWORD_PTR>(this)));
    auto weak = weak_from_this();
    source.TakeFocusRequested([weak](auto const&, auto const& args) {
        if (auto self = weak.lock(); self && !self->updating && !self->blocked) {
            auto reason = args.Request().Reason();
            navigate(self->parent, self->slot, reason == Reason::Last || reason == Reason::Left || reason == Reason::Up);
        }
    });
    if (kind == Sidebar) {
        controls::ListView list;
        list.SelectionMode(controls::ListViewSelectionMode::Single);
        list.IsItemClickEnabled(true);
        list.SelectionChanged([weak](auto const& sender, auto const&) {
            if (auto self = weak.lock(); self && !self->updating) {
                auto index = sender.template as<controls::ListView>().SelectedIndex();
                if (index < 0) { self->revision = 0; wake_ui(); }
                else if (uint32_t(index) != self->data.state) self->notify(uint32_t(index));
            }
        });
        control = list;
    } else if (kind == Calendar) {
        controls::CalendarView cal;
        cal.SelectionMode(controls::CalendarViewSelectionMode::Single);
        cal.FirstDayOfWeek(Windows::Globalization::DayOfWeek::Monday);
        cal.NumberOfWeeksInView(6);
        // The stock template pads both sides of every two-letter day
        // header. At sidebar width this breaks Mo and We across two lines.
        cal.Loaded([](wf::IInspectable const& sender, RoutedEventArgs const&) noexcept {
            try {
                auto calendar = sender.as<controls::CalendarView>();
                if (!Media::VisualTreeHelper::GetChildrenCount(calendar)) return;
                auto root = Media::VisualTreeHelper::GetChild(calendar, 0).try_as<FrameworkElement>();
                if (!root) return;
                auto names = root.FindName(L"WeekDayNames").try_as<controls::Panel>();
                if (!names) return;
                for (auto const& child : names.Children()) {
                    if (auto day = child.try_as<controls::TextBlock>()) {
                        auto pad = day.Padding();
                        day.Padding({0, pad.Top, 0, pad.Bottom});
                        day.TextWrapping(TextWrapping::NoWrap);
                    }
                }
            } catch (...) { report("calendar headers"); }
        });
        cal.IsGroupLabelVisible(false);
        cal.CalendarIdentifier(Windows::Globalization::CalendarIdentifiers::Gregorian());
        auto font = label(L"", L"DraculaLabelTextStyle");
        cal.DayItemFontSize(font.FontSize());
        cal.DayItemFontWeight(font.FontWeight());
        cal.CalendarViewDayItemChanging([weak](auto const&, auto const& args) noexcept {
            try {
                if (auto self = weak.lock(); self && !args.InRecycleQueue() && args.Phase() == 0)
                    self->density(args.Item());
            } catch (...) { report("calendar density"); }
        });
        cal.SelectedDatesChanged([weak](auto const& sender, auto const&) {
            try {
                if (auto self = weak.lock(); self && !self->updating) {
                    auto dates = sender.SelectedDates();
                    if (dates.Size()) {
                        auto day = date_number(dates.GetAt(0));
                        if (day != self->data.state) self->notify(day);
                    } else if (self->data.state) {
                        self->revision = 0;
                        wake_ui();
                    }
                }
            } catch (...) { report("calendar change"); }
        });
        control = cal;
    } else {
        controls::Button button;
        button.HorizontalContentAlignment(HorizontalAlignment::Center);
        button.VerticalContentAlignment(VerticalAlignment::Center);
        button.Click([weak](auto const&, auto const&) {
            if (auto self = weak.lock()) self->notify(1);
        });
        control = button;
    }
    control.MinWidth(0);
    control.MinHeight(0);
    control.HorizontalAlignment(HorizontalAlignment::Stretch);
    control.VerticalAlignment(VerticalAlignment::Stretch);
    control.KeyDown([weak](auto const&, Input::KeyRoutedEventArgs const& args) {
        if (args.Key() == Windows::System::VirtualKey::F6) {
            if (auto self = weak.lock()) { SetFocus(self->parent); args.Handled(true); }
        }
    });
    source.Content(control);
}

static void sidebar(controls::ListView const& list, Item const& next, Theme const& theme, bool rebuild) {
    if (rebuild) {
        list.Items().Clear();
        list.Background(brush(theme.sidebar));
        auto indicator = brush(theme.accent);
        for (auto name : { L"ListViewItemSelectionIndicatorBrush", L"ListViewItemSelectionIndicatorPointerOverBrush",
                           L"ListViewItemSelectionIndicatorPressedBrush", L"AccentFillColorDefaultBrush" }) {
            list.Resources().Insert(box_value(hstring(name)), indicator);
        }
        std::wstring_view names(next.text), badges(next.detail);
        unsigned row = 0;
        while (!names.empty()) {
            size_t split = names.find(L'\n');
            auto title = hstring(names.substr(0, split));
            controls::ListViewItem entry;
            entry.MinHeight(0);
            entry.Height(40);
            entry.Padding({14,0,10,0});
            entry.HorizontalContentAlignment(HorizontalAlignment::Stretch);
            entry.VerticalContentAlignment(VerticalAlignment::Center);
            controls::Grid content;
            content.ColumnSpacing(12);
            for (int i = 0; i < 3; ++i) {
                controls::ColumnDefinition col;
                col.Width({1, i == 1 ? GridUnitType::Star : GridUnitType::Auto});
                content.ColumnDefinitions().Append(col);
            }
            if (row < next.note.size()) {
                controls::FontIcon symbol;
                symbol.Glyph(hstring(std::wstring_view(next.note).substr(row,1)));
                symbol.FontSize(16);
                content.Children().Append(symbol);
            }
            auto name = label(title, L"DraculaBodyTextStyle");
            controls::Grid::SetColumn(name, 1);
            content.Children().Append(name);
            if (!badges.empty()) {
                auto end = badges.find(L'\n');
                auto value = hstring(badges.substr(0, end));
                if (!value.empty() && value != L"0") {
                    auto count = label(value, L"DraculaCaptionTextStyle");
                    count.Foreground(indicator);
                    controls::Border badge;
                    badge.Padding({7,2,7,2});
                    badge.CornerRadius({10,10,10,10});
                    badge.Background(brush(theme.accent, theme.dark ? 42 : 25));
                    badge.VerticalAlignment(VerticalAlignment::Center);
                    badge.Child(count);
                    controls::Grid::SetColumn(badge, 2);
                    content.Children().Append(badge);
                    title = title + L", " + value;
                }
                badges.remove_prefix(end == badges.npos ? badges.size() : end + 1);
            }
            entry.Content(content);
            Automation::AutomationProperties::SetName(entry, title);
            list.Items().Append(entry);
            ++row;
            if (split == names.npos) break;
            names.remove_prefix(split + 1);
        }
    }
    if (next.state >= list.Items().Size()) throw hresult_invalid_argument();
    if (list.SelectedIndex() != int(next.state)) list.SelectedIndex(int(next.state));
}

static void calendar(controls::CalendarView const& cal, Item const& next, Theme const& t) {
    auto accent = brush(t.accent);
    cal.Background(brush(t.surface));
    cal.BorderBrush(brush(t.ink, 25));
    cal.CornerRadius({8,8,8,8});
    cal.SelectedBorderBrush(accent);
    cal.SelectedHoverBorderBrush(accent);
    cal.SelectedForeground(accent);
    cal.TodayBackground(accent);
    cal.TodayForeground(brush(t.on_accent));
    auto dates = cal.SelectedDates();
    if (!dates.Size() || date_number(dates.GetAt(0)) != next.state) {
        auto date = date_time(next.state);
        if (date < cal.MinDate()) cal.MinDate(date);
        if (date > cal.MaxDate()) cal.MaxDate(date);
        dates.Clear();
        dates.Append(date);
        cal.SetDisplayDate(date);
    }
}

static void button(controls::Button const& b, Item const& next, Theme const& t) {
    bool selected = next.state == 1;
    b.IsEnabled(next.state != 2);
    b.Padding({6,0,6,0});
    b.CornerRadius({8,8,8,8});
    b.Background(brush(selected ? t.accent : t.surface));
    b.Foreground(brush(selected ? t.on_accent : t.ink));
    b.BorderBrush(brush(selected ? t.accent : t.ink, selected ? 255 : 38));
    b.Content(label(next.text, L"DraculaLabelTextStyle"));
}

static void agenda(controls::Button const& b, Item const& next, Theme const& t) {
    b.Background(brush(t.surface));
    b.BorderBrush(brush(t.ink, 25));
    b.CornerRadius({8,8,8,8});
    b.Padding({12,0,16,0});
    b.HorizontalContentAlignment(HorizontalAlignment::Stretch);
    controls::Grid grid;
    grid.ColumnSpacing(14);
    for (int i = 0; i < 3; ++i) {
        controls::ColumnDefinition col;
        col.Width({1, i == 1 ? GridUnitType::Star : GridUnitType::Auto});
        grid.ColumnDefinitions().Append(col);
    }
    if (!next.note.empty()) {
        auto time = label(next.note, L"DraculaLabelTextStyle");
        time.Foreground(brush(t.ink));
        controls::Border plate;
        plate.Background(brush(t.accent, t.dark ? 28 : 18));
        plate.CornerRadius({7,7,7,7});
        plate.Padding({10,8,10,8});
        plate.VerticalAlignment(VerticalAlignment::Center);
        plate.Child(time);
        grid.Children().Append(plate);
    }
    controls::StackPanel lines;
    lines.VerticalAlignment(VerticalAlignment::Center);
    lines.Spacing(2);
    auto title = label(next.text, L"DraculaBodyTextStyle");
    title.Foreground(brush(next.state ? t.muted : t.ink));
    if (next.state) title.TextDecorations(Windows::UI::Text::TextDecorations::Strikethrough);
    lines.Children().Append(title);
    if (!next.detail.empty()) {
        auto detail = label(next.detail, L"DraculaCaptionTextStyle");
        detail.Foreground(brush(t.muted));
        lines.Children().Append(detail);
    }
    controls::Grid::SetColumn(lines, 1);
    grid.Children().Append(lines);
    controls::FontIcon mark;
    mark.Glyph(next.state ? L"\uE73E" : L"\uEA3A");
    mark.FontSize(19);
    mark.Foreground(brush(next.state ? t.accent : t.muted));
    controls::Grid::SetColumn(mark, 2);
    grid.Children().Append(mark);
    b.Content(grid);
}

void Island::update(Item const& item, Theme const& theme, uint64_t rev) {
    bool changed = rev != revision;
    if (!changed && data == item) return;
    updating = true;
    if (changed) {
        control.RequestedTheme(theme.dark ? ElementTheme::Dark : ElementTheme::Light);
        control.Language(theme.language == 1 ? L"zh-Hant" : theme.language == 2 ? L"zh-Hans" : L"en-US");
        language = theme.language;
    }
    if (item.kind != Sidebar) {
        auto name = item.kind == Agenda ? item.note + L" " + item.text + L" " + item.detail : item.text;
        Automation::AutomationProperties::SetName(control, name);
    }
    switch (item.kind) {
    case Sidebar:
        sidebar(control.as<controls::ListView>(), item, theme, changed || item.text != data.text || item.note != data.note || item.detail != data.detail);
        break;
    case Calendar:
        if (month != item.state / 100 || levels != item.detail || accent != theme.accent) {
            month = item.state / 100;
            levels = item.detail;
            accent = theme.accent;
            if (control.IsLoaded()) refresh_days(control);
        }
        calendar(control.as<controls::CalendarView>(), item, theme);
        break;
    case Button: button(control.as<controls::Button>(), item, theme); break;
    case Agenda: agenda(control.as<controls::Button>(), item, theme); break;
    default: throw hresult_invalid_argument();
    }
    data = item;
    revision = rev;
    updating = false;
}

void Island::place(DraculaWinItem const& r, float factor, float zoom) {
    auto px = [factor](double n) -> LONG {
        if (!std::isfinite(n) || std::abs(n * factor) > 16777216) throw hresult_invalid_argument();
        return LONG(std::round(n * factor));
    };
    RECT frame{px(r.x),px(r.y),px(r.x + r.w),px(r.y + r.h)};
    RECT cut{px(r.cx),px(r.cy),px(r.cx + r.cw),px(r.cy + r.ch)};
    RECT visible{};
    if (!IntersectRect(&visible, &frame, &cut)) {
        source.SiteBridge().Hide();
        bounds = {};
        return;
    }
    // The Blood frame already includes zoom. XAML also needs the combined
    // scale for its text, icons and hit testing when the display changes.
    const float scale = factor * zoom;
    if (raster == scale && EqualRect(&bounds,&frame) && EqualRect(&visible,&clip)) return;
    auto bridge = source.SiteBridge();
    if (raster != scale) {
        bridge.OverrideScale(scale);
        raster = scale;
    }
    bridge.MoveAndResize({frame.left, frame.top, frame.right - frame.left, frame.bottom - frame.top});
    // Crop the existing HWND, keeping the calendar and the card at full size.
    HRGN region = nullptr;
    if (!EqualRect(&visible, &frame)) {
        region = CreateRectRgn(visible.left-frame.left, visible.top-frame.top,
            visible.right-frame.left, visible.bottom-frame.top);
        check_bool(region != nullptr);
    }
    if (!SetWindowRgn(child, region, TRUE)) {
        if (region) DeleteObject(region);
        throw hresult_error(E_FAIL);
    }
    if (!bridge.IsVisible()) bridge.Show();
    bounds = frame;
    clip = visible;
}

void clear(HWND parent) noexcept;
LRESULT CALLBACK parent_proc(HWND parent, UINT msg, WPARAM w, LPARAM l, UINT_PTR, DWORD_PTR) {
    if (msg == WM_DESTROY || msg == WM_NCDESTROY) clear(parent);
    if (msg == WM_KEYDOWN && w == VK_F6) {
        navigate(parent, 0, (GetKeyState(VK_SHIFT) & 0x8000) != 0);
        return 0;
    }
    return DefSubclassProc(parent, msg, w, l);
}

void clear(HWND parent) noexcept {
    if (GetCurrentThreadId() != ui_thread) return;
    auto removed = frames().extract(parent);
    if (removed) RemoveWindowSubclass(parent, parent_proc, 1);
}

uint32_t begin(HWND parent, Theme const* t) noexcept {
    try {
        if (!t || !available(parent) || !std::isfinite(t->scale) || t->scale <= 0) return 0;
        auto [pos, added] = frames().try_emplace(parent);
        if (added) check_bool(SetWindowSubclass(parent, parent_proc, 1, 0));
        auto& frame = pos->second;
        if (memcmp(&frame.theme, t, sizeof(Theme))) {
            frame.theme = *t;
            ++frame.revision;
        }
        frame.syncing = true;
        frame.order.clear();
        frame.covers.clear();
        for (auto& [_, island] : frame.slots) island->seen = false;
        return 1;
    } catch (...) { report("begin"); clear(parent); return 0; }
}

uint32_t block(HWND parent, float x, float y, float width, float height) noexcept {
    try {
        if (GetCurrentThreadId() != ui_thread || !(width > 0) || !(height > 0)) return 0;
        auto& f = frames().at(parent);
        if (!f.syncing || !f.order.empty()) return 0;
        const double dpi = GetDpiForWindow(parent) / 96.0;
        auto edge = [dpi](double n, bool last) -> LONG {
            double px = n * dpi;
            if (!std::isfinite(px) || std::abs(px) > 16777216) throw hresult_invalid_argument();
            return LONG(last ? std::ceil(px) : std::floor(px));
        };
        // Round outward, including fractional edges at 125% or 150% DPI.
        f.covers.push_back({edge(x, false), edge(y, false), edge(x + width, true), edge(y + height, true)});
        return 1;
    } catch (...) { report("overlay"); clear(parent); return 0; }
}

uint32_t place(HWND parent, DraculaWinItem const* r) noexcept {
    try {
        if (!r || !r->slot || r->kind < Sidebar || r->kind > Agenda || GetCurrentThreadId() != ui_thread) return 0;
        auto& f = frames().at(parent);
        if (!f.syncing || f.order.size() >= 64) return 0;
        auto& ptr = f.slots[r->slot];
        if (ptr && ptr->seen) return 0;
        // Recreate only the calendar on a locale change. A live Language
        // update otherwise scrolls WinUI to MinDate, losing the visible month.
        if (!ptr || ptr->data.kind != r->kind || (r->kind == Calendar && ptr->language != f.theme.language)) {
            f.forget(r->slot);
            ptr = std::make_shared<Island>();
            ptr->open(parent, r->slot, r->kind);
        }
        Item item{r->kind, r->state, decode(r->text, r->text_len),
            decode(r->detail, r->detail_len), decode(r->note, r->note_len)};
        ptr->update(item, f.theme, f.revision);
        ptr->place(*r, GetDpiForWindow(parent) / 96.0f, f.theme.scale);
        ptr->guard(f);
        ptr->seen = true;
        f.order.push_back(r->slot);
        return 1;
    } catch (...) { report("place"); clear(parent); return 0; }
}

uint32_t finish(HWND parent) noexcept {
    try {
        if (GetCurrentThreadId() != ui_thread) return 0;
        auto& f = frames().at(parent);
        if (!f.syncing) return 0;
        for (auto i = f.slots.begin(); i != f.slots.end();) {
            if (i->second->seen) { ++i; continue; }
            f.forget(i->first);
            i = f.slots.erase(i);
        }
        f.syncing = false;
        return 1;
    } catch (...) { report("end"); clear(parent); return 0; }
}

uint64_t pop(HWND parent) noexcept {
    if (GetCurrentThreadId() != ui_thread) return 0;
    auto it = frames().find(parent);
    if (it == frames().end()) return 0;
    auto& queue = it->second.events;
    if (queue.empty()) return 0;
    auto event = queue.front();
    queue.pop_front();
    return event;
}
}

extern "C" __declspec(dllexport) const DraculaWinAPI* dracula_winui_connect(uint32_t abi, void (*wake)(void)) {
    if (abi != DRACULA_WINUI_ABI || !wake) return nullptr;
    static const DraculaWinAPI api{available, begin, block, place, finish, pop, clear};
    wake_ui = wake;
    return &api;
}
