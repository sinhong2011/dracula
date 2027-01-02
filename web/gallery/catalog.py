"""Generate the browser catalog and static documentation from the desktop gallery."""

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GALLERY = ROOT / "examples/gallery"
DOCS = ROOT / "docs"
SITE = "https://sinhong2011.github.io/dracula/"
REPO = "https://github.com/sinhong2011/dracula"
RELEASE = "v" + (ROOT / "VERSION").read_text().strip()
BLOOD = re.search(r'toolchain: "([^"]+)"', (ROOT / "workspace.blood").read_text())[1]
LOCALES = ["en", "zh-Hant", "zh-Hans"]
# Display order is independent of the stable WASM selector order in ENTRIES.
GROUPS = {
    "controls": ["button", "button-group", "switch", "checkbox", "radio-group", "segmented", "slider", "field", "menu"],
    "forms": ["stepper", "rating", "search-field", "tag-group", "swatch-picker", "listbox", "time-picker"],
    "display": ["badge", "avatar", "avatar-group", "accordion", "collapsible", "kbd", "stat-card", "data-grid", "advanced-grid", "empty-state"],
    "navigation": ["breadcrumb", "pagination", "tabs"],
    "charts": ["sparkline", "bars", "ring", "progress", "bar-chart", "area-chart", "donut-chart",
               "heatmap", "gauge", "breakdown-chart"],
    "feedback": ["notice", "banner", "toast", "dialog", "tooltip", "loading-button", "spinner", "skeleton", "progress-tracker"],
    "motion": ["navigation", "pane", "popup", "control"],
    "conversation": ["chat-bubble", "activity-log", "task-list", "approval-card", "question-card", "composer", "command-bar"],
    "planner": ["week-strip", "calendar", "task-row", "agenda-row", "duration-picker", "usage-ring"],
}
# Add slugs here only while a component is newer than the published kit.
DAYBOOK_IDS = set(GROUPS["conversation"] + GROUPS["planner"])
MAIN_ONLY = set()
SEARCH_ALIASES = {
    "approval-card": ["DiffLine", "patch", "diff", "核准", "批准"],
    "calendar": ["dracula.calendar_compact", "month", "月曆", "月历"],
    "command-bar": ["command palette", "命令面板", "指令面板"],
    "data-grid": ["dracula.table", "datagrid", "data table", "資料網格", "数据网格"],
    "advanced-grid": ["dracula.update_grid", "GridModel", "GridSpec", "virtualized table", "editable table", "frozen columns",
                      "advanced_grid_with", "sticky sections", "row heights", "move rows", "自訂儲存格", "自定义单元格",
                      "虛擬化表格", "虚拟化表格", "編輯儲存格", "编辑单元格", "凍結欄位", "冻结列"],
    "loading-button": ["dracula.loading_state", "busy", "下載", "下载"],
    "spinner": ["indeterminate progress", "loading indicator"],
}

# English, Traditional Chinese, Simplified Chinese. Names come from cards.blood.
KEY = ("Stable ID within the parent.", "在父層中保持不變的識別碼。", "在父级中保持不变的标识符。")
PALETTE = ("Theme colors from dracula.palette(app.dark).", "由 dracula.palette(app.dark) 取得的主題色。", "由 dracula.palette(app.dark) 获取的主题色。")
TRACK = ("Color of the empty track.", "未填滿部分的顏色。", "未填充部分的颜色。")
INK = ("Color of the completed portion.", "已完成部分的顏色。", "已完成部分的颜色。")
VALUE = ("Completed amount in the same units as total.", "完成量，單位與 total 相同。", "完成量，单位与 total 相同。")
TOTAL = ("Full amount. Defaults to 1.0. Use 100.0 for percentages.", "總量預設為 1.0。使用百分比時傳入 100.0。", "总量默认为 1.0。使用百分比时传入 100.0。")
BASE = ("Style to animate. Defaults to an empty ui.Style.", "要套用動效的樣式，預設為空的 ui.Style。", "要应用动效的样式，默认为空的 ui.Style。")
IMMEDIATE = ("Set true to skip the fade and allow input on the first frame.", "設為 true 可略過淡入，第一格就能接受輸入。", "设为 true 可跳过淡入，第一帧就能接受输入。")

SERIES = ("Up to 64 samples in display order. The largest sets the scale.",
          "按顯示順序傳入最多 64 筆資料，以最大值決定比例。", "按显示顺序传入最多 64 条数据，以最大值确定比例。")
SHARES = ("Up to 64 weights. Colors cycle through accent, success, warning and danger in order.",
          "最多 64 個權重，依序循環使用強調、成功、警告和危險色。", "最多 64 个权重，依次循环使用强调、成功、警告和危险色。")
PLOT = ("Plot size in points, at least 12 on each axis.", "繪圖尺寸，寬高至少各 12 點。", "绘图尺寸，宽高至少各 12 点。")

LIVE_METER = ("On main, pass true during direct dragging or when the value already animates. Defaults to false.",
              "在 main 分支上，拖曳期間或數值已有動畫時傳入 true。預設為 false。",
              "在 main 分支上，拖动期间或数值已有动画时传入 true。默认为 false。")

COMMON = {
    "v": ("Current view passed to draw.", "傳入 draw 的目前檢視。", "传入 draw 的当前视图。"),
    "app": ("App instance that owns the message.", "儲存這則訊息的應用程式實例。", "存储这条消息的应用实例。"),
    "p": PALETTE,
    "key": KEY,
    "size": ("Chart width and height in points.", "圖表的寬度與高度，單位為點。", "图表的宽度和高度，单位为点。"),
    "track": TRACK,
}

# Each example can override the shared descriptions for specific parameters.
ENTRIES = [
    (
        "Buttons", "button", "kit", "action",
        ("Try Save, Cancel and Delete to compare button styles.",
         "試按儲存、取消與刪除，比較三種按鈕樣式。", "试按保存、取消和删除，比较三种按钮样式。"),
        ("Use .Primary for the main action and .Danger for destructive actions. Handle each message in update.",
         "主要操作用 .Primary，刪除等操作用 .Danger。請在 update 處理各個訊息。",
         "主要操作用 .Primary，删除等操作用 .Danger。请在 update 中处理各条消息。"),
        {
            "p": PALETTE,
            "key": KEY,
            "text": ("Label shown on the button.", "按鈕上的文字。", "按钮上的文字。"),
            "tone": ("Choose .Primary, .Plain, .Quiet or .Danger.", "可選 .Primary、.Plain、.Quiet 或 .Danger。", "可选 .Primary、.Plain、.Quiet 或 .Danger。"),
            "msg": ("Message sent on activation.", "啟用按鈕時送出的訊息。", "激活按钮时发送的消息。"),
        },
    ),
    (
        "Switch", "switch", "controls", "toggle",
        ("Turn automatic saving on or off.", "開啟或關閉自動儲存。", "开启或关闭自动保存。"),
        ("Draw the visible label beside the switch. Pass the same text to label for screen readers.",
         "在開關旁顯示說明文字，並將相同文字傳給 label，供螢幕閱讀器使用。",
         "在开关旁显示说明文字，并将相同文字传给 label，供屏幕阅读器使用。"),
        {
            "key": KEY,
            "label": ("Accessible name for the switch.", "供輔助技術讀取的開關名稱。", "供辅助技术读取的开关名称。"),
            "checked": ("Current on or off state.", "目前的開關狀態。", "当前的开关状态。"),
            "action": ("Message to toggle the value in your model.", "用於切換模型中布林值的訊息。", "用于切换模型中布尔值的消息。"),
            "spec": ("Track colors, thumb, size, hit height and disabled state.", "軌道顏色、滑塊、尺寸、點擊區高度與停用狀態。", "轨道颜色、滑块、尺寸、点击区高度和禁用状态。"),
        },
    ),
    (
        "Segments", "segmented", "adjust", "segmented",
        ("Switch between day, week and month.", "切換日、週、月三種範圍。", "切换日、周、月三种范围。"),
        ("Give each label a unique integer. Keep those values stable when translating the labels.",
         "每個選項配一個不重複的整數。切換語言時只更新文字，保留原值。",
         "每个选项配一个不重复的整数。切换语言时只更新文字，保留原值。"),
        {
            "labels": ("Visible options in display order.", "依顯示順序排列的選項文字。", "按显示顺序排列的选项文字。"),
            "values": ("One integer per label in the same order.", "依相同順序為每個選項指定整數。", "按相同顺序为每个选项指定整数。"),
            "selected": ("Value to highlight. An unknown value leaves all options clear.", "要標示的值。找不到時不選取任何項目。", "要突出显示的值。找不到时不选中任何项。"),
            "spec": ("Cell width, colors and font.", "各段寬度、顏色與字型。", "各段宽度、颜色和字体。"),
            "pick": ("Maps the chosen value to a message.", "將選定的值轉換成訊息。", "将选中的值转换为消息。"),
        },
    ),
    (
        "Slider", "slider", "adjust", "percent_slider",
        ("Drag the thumb or use the arrow keys to adjust the percentage.",
         "拖曳滑塊或用方向鍵調整百分比。", "拖动滑块或用方向键调整百分比。"),
        ("Store both fields from .Drag. Pass live back on the next draw so the thumb follows the pointer without easing.",
         "儲存 .Drag 的兩個欄位。下次繪製時傳回 live，讓滑塊在拖曳時緊跟指標。",
         "保存 .Drag 的两个字段。下次绘制时传回 live，让滑块在拖动时紧跟指针。"),
        {
            "label": ("Accessible name for the slider.", "供輔助技術讀取的滑桿名稱。", "供辅助技术读取的滑块名称。"),
            "value": ("Integer percentage clamped to 0–100.", "整數百分比，限制在 0 到 100 之間。", "整数百分比，限制在 0 到 100 之间。"),
            "live": ("True during a drag. Clear on release or cancel.", "拖曳時為 true，放開或取消時設為 false。", "拖动时为 true，松开或取消时设为 false。"),
            "spec": ("Width, colors, optional ticks and wheel input.", "寬度、顏色，以及選用的刻度與滾輪輸入。", "宽度、颜色，以及可选的刻度与滚轮输入。"),
            "change": ("Converts .Set, .Drag or .Wheel into a message.", "將 .Set、.Drag 或 .Wheel 轉換成訊息。", "将 .Set、.Drag 或 .Wheel 转换为消息。"),
        },
    ),
    (
        "Field", "field", "kit", "field",
        ("Type a message and press Enter to submit it.",
         "輸入訊息後按 Enter 送出。", "输入消息后按 Enter 提交。"),
        ("Apply edits with s.draft.apply_change. If you add a submit button, check that marked_line is empty before sending.",
         "用 s.draft.apply_change 套用編輯。若另設送出按鈕，先確認 marked_line 為空，避免中斷組字。",
         "用 s.draft.apply_change 应用编辑。若另设提交按钮，先确认 marked_line 为空，避免中断输入法组字。"),
        {
            "key": ("ID of the input itself. Use it to request focus.", "輸入框本身的識別碼，可用來要求焦點。", "输入框本身的标识符，可用于请求焦点。"),
            "hint": ("Placeholder shown when the field is empty.", "輸入框為空時顯示的提示文字。", "输入框为空时显示的提示文字。"),
            "model": ("Text, selection and IME composition state.", "文字、選取範圍與輸入法組字狀態。", "文本、选区和输入法组字状态。"),
            "submit": ("Message for Enter after composition finishes.", "完成組字後按 Enter 送出的訊息。", "完成组字后按 Enter 发送的消息。"),
            "edit": ("Wraps each edit in an app message.", "將每次編輯包裝成應用程式訊息。", "将每次编辑包装成应用消息。"),
        },
    ),
    (
        "Line", "sparkline", "charts", "sparkline",
        ("Switch time ranges to compare peaks across 17 samples.",
         "切換時間範圍，比較 17 筆樣本的高峰。", "切换时间范围，比较 17 个样本的峰值。"),
        ("Keep count equal to the sample length. An incomplete series draws a flat baseline.",
         "讓 count 與樣本數一致。資料不完整時只會畫出水平基線。",
         "让 count 与样本数一致。数据不完整时只会画出水平基线。"),
        {
            "size": ("Width and height of the chart in points.", "圖表的寬度與高度，單位為點。", "图表的宽度和高度，单位为点。"),
            "samples": ("Values in drawing order, scaled to the peak.", "依繪製順序排列的數值，以峰值決定比例。", "按绘制顺序排列的数值，以峰值决定比例。"),
            "color": ("Line color and tint for the area below it.", "折線與下方漸層使用的顏色。", "折线与下方渐变使用的颜色。"),
            "count": ("Expected sample count. Use 2 to 65 points.", "預期樣本數，請使用 2 到 65 個點。", "预期样本数，请使用 2 到 65 个点。"),
        },
    ),
    (
        "Bars", "bars", "charts", "mirrored_bars",
        ("Compare incoming and outgoing traffic on one axis.",
         "沿著同一條中軸比較傳入與傳出流量。", "沿着同一条中轴比较传入与传出流量。"),
        ("Pair the samples by index. Both series use the same peak, so equal values produce equal bar lengths.",
         "依索引配對上下兩組資料。兩者共用峰值，數值相同的長條會等長。",
         "按索引配对上下两组数据。两者共用峰值，数值相同的柱子会等长。"),
        {
            "upper": ("Values that extend above the axis.", "從中軸向上延伸的數值。", "从中轴向上延伸的数值。"),
            "lower": ("Values that extend below the axis.", "從中軸向下延伸的數值。", "从中轴向下延伸的数值。"),
            "colors": ("Colors for both series, the tracks and the axis.", "兩組長條、底軌與中軸的顏色。", "两组柱子、底轨和中轴的颜色。"),
            "count": ("Expected length of each series.", "每組資料的預期長度。", "每组数据的预期长度。"),
            "active": ("Defaults to true. Set false to show only the grid.", "預設為 true。設為 false 時只顯示格線。", "默认为 true。设为 false 时只显示网格。"),
        },
    ),
    (
        "Ring", "ring", "controls", "progress_ring",
        ("Press +10 to extend the arc clockwise or −10 to shorten it.",
         "按 +10 讓圓弧順時針延伸，按 −10 縮短圓弧。", "按 +10 让圆弧顺时针延伸，按 −10 缩短圆弧。"),
        ("Use a square canvas for an even margin. The ring fits the shorter side and starts at the top.",
         "使用正方形畫布可讓四邊留白一致。進度環會配合短邊縮放，從頂端開始繪製。",
         "使用正方形画布可让四边留白一致。进度环会适应短边缩放，从顶端开始绘制。"),
        {
            "size": ("Canvas dimensions in points.", "畫布尺寸，單位為點。", "画布尺寸，单位为点。"),
            "track": TRACK,
            "ink": INK,
            "value": VALUE,
            "total": TOTAL,
            "width": ("Stroke width in points. Defaults to 3.0.", "線寬預設為 3.0 點。", "线宽默认为 3.0 点。"),
            "live": LIVE_METER,
        },
    ),
    (
        "Progress", "progress", "charts", "progress",
        ("Adjust the percentage with −10 and +10 to see the bar fill.",
         "用 −10 和 +10 調整百分比，觀察進度條的長度。", "用 −10 和 +10 调整百分比，观察进度条的长度。"),
        ("Pass completed and total counts directly. The bar stops at full width and stays empty for a nonpositive total.",
         "直接傳入完成量與總量。進度條最長填至全寬，總量小於或等於零時顯示空白軌道。",
         "直接传入完成量和总量。进度条最长填至全宽，总量小于或等于零时显示空白轨道。"),
        {
            "key": ("ID of the full track.", "整條軌道的識別碼。", "整条轨道的标识符。"),
            "fill_key": ("Child ID for measuring the fill in tests.", "填滿區域的子識別碼，可在測試中量測寬度。", "填充区域的子标识符，可在测试中测量宽度。"),
            "size": ("Full width and thickness of the bar in points.", "進度條的總寬與厚度，單位為點。", "进度条的总宽和厚度，单位为点。"),
            "ink": INK,
            "value": VALUE,
            "total": TOTAL,
            "live": LIVE_METER,
        },
    ),
    (
        "Notice", "notice", "kit", "notice",
        ("Compare information, success and error messages in place.",
         "比較一般、成功與錯誤提示在頁面中的樣式。", "比较一般、成功和错误提示在页面中的样式。"),
        ("Give each notice its own key. The symbol and color follow the tone, and screen readers announce the message politely.",
         "每則提示使用不同的識別碼。圖示與顏色會配合提示類型，螢幕閱讀器會等到適當時機再朗讀。",
         "每条提示使用不同的标识符。图标和颜色会配合提示类型，屏幕阅读器会等到适当时机再朗读。"),
        {
            "p": PALETTE,
            "key": KEY,
            "text": ("Message that wraps to the available width.", "依可用寬度自動換行的訊息。", "按可用宽度自动换行的消息。"),
            "tone": ("Choose .Info, .Success, .Warning or .Error.", "可選 .Info、.Success、.Warning 或 .Error。", "可选 .Info、.Success、.Warning 或 .Error。"),
        },
    ),
    (
        "Toast", "toast", "app", "App.flash",
        ("Show a save confirmation that clears after 2.4 seconds.",
         "顯示儲存確認通知，2.4 秒後自動清除。", "显示保存确认通知，2.4 秒后自动清除。"),
        ("Call app.flash in update. In draw, show app.message with dracula.notice. A new message replaces the previous one.",
         "在 update 呼叫 app.flash，在 draw 用 dracula.notice 顯示 app.message。新通知會取代前一則。",
         "在 update 中调用 app.flash，在 draw 中用 dracula.notice 显示 app.message。新通知会替换上一条。"),
        {
            "text": ("Message to display. An empty string clears it.", "要顯示的訊息。傳入空字串即可清除。", "要显示的消息。传入空字符串即可清除。"),
            "error": ("Set true to mark the message as an error.", "設為 true 可將訊息標為錯誤。", "设为 true 可将消息标为错误。"),
            "ms": ("Duration in milliseconds. The default is 2400. Zero keeps it visible.", "顯示時間預設為 2400 毫秒。設為零會持續顯示。", "显示时间默认为 2400 毫秒。设为零会持续显示。"),
        },
    ),
    (
        "Dialog", "dialog", "controls", "floating_panel",
        ("Open the dialog and confirm or cancel the action.",
         "開啟對話框，選擇確認或取消。", "打开对话框，选择确认或取消。"),
        ("Place the panel in a stack. Disable background controls while it is open and return focus to the opener on close.",
         "在堆疊中顯示對話框，開啟時停用背景控制項，關閉後將焦點還給原按鈕。",
         "在堆叠中显示对话框，打开时禁用背景控件，关闭后将焦点还给原按钮。"),
        {
            "layer": ("Key for the overlay and its backdrop.", "浮層與背景遮罩的識別碼。", "浮层和背景遮罩的标识符。"),
            "key": ("Panel ID under the layer’s position node.", "浮層中 position 節點下的面板識別碼。", "浮层中 position 节点下的面板标识符。"),
            "box": ("Panel dimensions, spacing and style.", "面板的尺寸、間距與樣式。", "面板的尺寸、间距和样式。"),
            "spec": ("Position, scrolling, scrim and shadow. Centers by default.", "位置、捲動、遮罩與陰影。預設置中。", "位置、滚动、遮罩和阴影。默认居中。"),
            "backdrop": ("Use .Dialog to block clicks behind the panel.", "使用 .Dialog 攔截面板後方的點擊。", "使用 .Dialog 拦截面板后方的点击。"),
            "body": ("Draw the dialog contents and actions here.", "在此繪製對話框內容與操作按鈕。", "在此绘制对话框内容和操作按钮。"),
        },
    ),
    (
        "Navigation", "navigation", "motion", "animated",
        ("Replay the short entrance for a navigation item.",
         "重播導覽項目的短距離進場動畫。", "重播导航项的短距离入场动画。"),
        ("Keep the parent mounted. Change the child key when the destination changes to replay the entrance.",
         "保留父層，切換目的地時再變更子項目的識別碼，讓進場動畫重新播放。",
         "保留父级，切换目标页面时再更改子项的标识符，让入场动画重新播放。"),
        {
            "effect": (".Navigation rises 4 points with a 250 ms spring.",
                       ".Navigation 使用 250 毫秒的彈簧動畫向上移動 4 點。", ".Navigation 使用 250 毫秒的弹簧动画向上移动 4 点。"),
            "base": BASE,
            "immediate_input": IMMEDIATE,
        },
    ),
    (
        "Pane", "pane", "motion", "animated",
        ("Replay a content pane sliding up and fading in.",
         "重播內容面板向上滑動並淡入的效果。", "重播内容面板向上滑动并淡入的效果。"),
        ("For a pane with an autofocus field, set immediate_input to true. The pane still slides in while the field accepts typing.",
         "面板內有自動聚焦的輸入框時，將 immediate_input 設為 true，滑入期間就能打字。",
         "面板内有自动聚焦的输入框时，将 immediate_input 设为 true，滑入期间就能打字。"),
        {
            "effect": (".Pane rises 10 points with a 300 ms spring.",
                       ".Pane 使用 300 毫秒的彈簧動畫向上移動 10 點。", ".Pane 使用 300 毫秒的弹簧动画向上移动 10 点。"),
            "base": BASE,
            "immediate_input": IMMEDIATE,
        },
    ),
    (
        "Popup", "popup", "motion", "animated",
        ("Replay a popup settling into place from above.",
         "重播彈出視窗從上方滑入的效果。", "重播弹出窗口从上方滑入的效果。"),
        ("Mount the popup when it opens. Removing it closes it immediately because this effect has no exit fade.",
         "開啟時掛載彈出視窗。此動效沒有退場淡出，移除視窗就會立即關閉。",
         "打开时挂载弹出窗口。此动效没有退场淡出，移除窗口就会立即关闭。"),
        {
            "effect": (".Popup drops 6 points with a 210 ms spring.",
                       ".Popup 使用 210 毫秒的彈簧動畫向下移動 6 點。", ".Popup 使用 210 毫秒的弹簧动画向下移动 6 点。"),
            "base": BASE,
            "immediate_input": IMMEDIATE,
        },
    ),
    (
        "Control", "control", "motion", "animated",
        ("Toggle the color and corner radius of one control.",
         "切換同一控制項的顏色與圓角半徑。", "切换同一控件的颜色与圆角半径。"),
        ("Keep the same key as the style changes. Replacing the control loses its previous shape and color.",
         "變更樣式時保留相同的識別碼。若換成新控制項，就無法從原本的形狀與顏色開始過渡。",
         "更改样式时保留相同的标识符。若换成新控件，就无法从原来的形状和颜色开始过渡。"),
        {
            "effect": (".Control uses a 180 ms spring for style changes without an entrance offset.",
                       ".Control 使用 180 毫秒的彈簧動畫切換樣式，進場時沒有位移。", ".Control 使用 180 毫秒的弹簧动画切换样式，入场时没有位移。"),
            "base": ("Set bg and radius to the target color and corner radius.", "用 bg 和 radius 指定目標顏色與圓角半徑。", "用 bg 和 radius 指定目标颜色和圆角半径。"),
            "immediate_input": ("This preset already skips the entrance fade.", "此預設本身就會略過進場淡入。", "此预设本身就会跳过入场淡入。"),
        },
    ),
    (
        "Menu", "menu", "menu", "menu",
        ("Choose a language for this preview. The documentation stays in your current language.",
         "試著在選單中切換語言。這只會改變範例中的選項，文件語言會保持不變。",
         "试着在菜单中切换语言。这里只会改变示例中的选项，文档语言保持不变。"),
        ("Store dracula.MenuState in your model. Handle Msg.Menu(change) with dracula.update_menu(mut app.state.menu, mut cmds, change). Use ↑ and ↓ to move, Enter to select and Escape to cancel.",
         "在模型中存放 dracula.MenuState，收到 Msg.Menu(change) 時呼叫 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下鍵移動、Enter 選取、Esc 取消。",
         "在模型中存储 dracula.MenuState，收到 Msg.Menu(change) 时调用 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下键移动、Enter 选择、Esc 取消。"),
        {
            "labels": ("Options in display order. Keep the same order when translating them.",
                       "依顯示順序排列的選項。翻譯時請保留原本的順序。", "按显示顺序排列的选项。翻译时请保留原顺序。"),
            "state": ("Tracks the selected index and whether the menu is open.",
                      "記錄選取項目的索引和選單開啟狀態。", "记录选中项的索引和菜单打开状态。"),
            "spec": ("Position and width in points. By default the trigger is centered horizontally.",
                     "位置與寬度，單位為點。觸發按鈕預設水平置中。", "位置和宽度，单位为点。触发按钮默认水平居中。"),
            "send": ("Wrap each MenuChange in an app message.",
                     "將每次 MenuChange 轉成應用程式訊息。", "将每次 MenuChange 转为应用消息。"),
        },
    ),
    (
        "Tooltip", "tooltip", "tooltip", "tooltip",
        ("Hover over Storage, focus it with Tab or tap it to see how much space is in use. Press Escape to dismiss.",
         "將游標移到「儲存空間」、按 Tab 聚焦或輕觸按鈕，即可查看用量。按 Esc 關閉提示。",
         "将鼠标移到“存储空间”、按 Tab 聚焦或轻触按钮，即可查看用量。按 Esc 关闭提示。"),
        ("Start with dracula.TooltipState.Hidden. In update, assign the state from Msg.Tip(state) to app.state.tip. Reserve 40 points above the button for the hint.",
         "初始狀態設為 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 時，將 state 寫入 app.state.tip。按鈕上方需預留 40 點顯示提示。",
         "初始状态设为 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 时，将 state 写入 app.state.tip。按钮上方需预留 40 点显示提示。"),
        {
            "text": ("Short explanation of the control. An empty string disables the hint.",
                     "簡短說明控制項的用途。傳入空字串可停用提示。", "简短说明控件的用途。传入空字符串可停用提示。"),
            "state": ("Hidden, Visible or Dismissed. After Escape, moving within the button keeps the hint closed.",
                      "可為 Hidden、Visible 或 Dismissed。按 Esc 後，在按鈕內移動游標不會再次開啟提示。",
                      "可为 Hidden、Visible 或 Dismissed。按 Esc 后，在按钮内移动鼠标不会再次打开提示。"),
            "send": ("Convert a tooltip state change into an app message.",
                     "將提示狀態的變更轉成應用程式訊息。", "将提示状态的变化转为应用消息。"),
            "trigger": ("Draw one focusable button. Keep its action or send .Visible for a help button.",
                        "繪製一個可聚焦的按鈕。保留原本操作，或讓說明按鈕送出 .Visible。",
                        "绘制一个可聚焦的按钮。保留原本操作，或让帮助按钮发送 .Visible。"),
        },
    ),
    (
        "Checkbox", "checkbox", "widgets", "checkbox",
        ("Choose email updates, push notifications or both.",
         "選擇電子郵件更新、推播通知，或同時開啟兩者。", "选择邮件更新、推送通知，或同时开启两者。"),
        ("Keep a Boolean for each independent choice. Toggle it in update when the box or its label is activated.",
         "每個選項各用一個布林值。使用者點選方塊或文字時，在 update 切換對應的值。",
         "每个选项各用一个布尔值。用户点击方框或文字时，在 update 中切换对应的值。"),
        {
            "label": ("Visible and accessible label.", "畫面與螢幕閱讀器共用的標籤。", "界面和屏幕阅读器共用的标签。"),
            "checked": ("True draws the check mark.", "設為 true 時顯示勾號。", "设为 true 时显示对勾。"),
            "msg": ("Message sent when the choice is toggled.", "切換選項時送出的訊息。", "切换选项时发送的消息。"),
        },
    ),
    (
        "RadioGroup", "radio-group", "widgets", "radio_group",
        ("Pick a delivery frequency with a click or the arrow keys.",
         "點選選項或使用方向鍵選擇通知頻率。", "点击选项或使用方向键选择通知频率。"),
        ("In update, store choice.index and call choice.focus(mut cmds) so focus follows the selected option.",
         "在 update 儲存 choice.index，並呼叫 choice.focus(mut cmds)，讓焦點移到選取的項目。",
         "在 update 中保存 choice.index，调用 choice.focus(mut cmds)，让焦点移到选中的项目。"),
        {
            "labels": ("Options in display order.", "依顯示順序排列的選項。", "按显示顺序排列的选项。"),
            "selected": ("Zero-based index of the selected option.", "選取項目的索引，從 0 開始。", "选中项的索引，从 0 开始。"),
            "pick": ("Wrap the index and focus ID in an app message.", "將索引和焦點識別碼轉成訊息。", "将索引和焦点标识符转为消息。"),
        },
    ),
    (
        "Badge", "badge", "widgets", "badge",
        ("Move a draft through review to publication and watch its status change.",
         "將草稿送審再發佈，觀察狀態徽章的變化。", "将草稿送审再发布，观察状态徽章的变化。"),
        ("Pair a short status label with a tone. Keep the label meaningful even when the color is hard to distinguish.",
         "搭配簡短的狀態文字與顏色，讓使用者在難以分辨顏色時也能讀懂狀態。",
         "搭配简短的状态文字和颜色，让用户在难以分辨颜色时也能读懂状态。"),
        {
            "text": ("Status label.", "狀態文字。", "状态文字。"),
            "tone": ("Choose .Info, .Success, .Warning or .Error.", "可選 .Info、.Success、.Warning 或 .Error。", "可选 .Info、.Success、.Warning 或 .Error。"),
        },
    ),
    (
        "Avatar", "avatar", "widgets", "avatar",
        ("Switch people to see their initials in a circular avatar.",
         "切換人物，查看圓形頭像中的姓名縮寫。", "切换人物，查看圆形头像中的姓名缩写。"),
        ("Provide initials separately from the full name so you can choose a suitable abbreviation for each language.",
         "分別提供縮寫和全名，方便依語言選擇合適的簡稱。", "分别提供缩写和全名，方便按语言选择合适的简称。"),
        {
            "initials": ("Short text inside the circle.", "圓形內的簡短文字。", "圆形内的简短文字。"),
            "name": ("Full name for assistive technology.", "供輔助技術讀取的全名。", "供辅助技术读取的全名。"),
            "size": ("Diameter in points.", "直徑，單位為點。", "直径，单位为点。"),
        },
    ),
    (
        "Breadcrumb", "breadcrumb", "widgets", "breadcrumb",
        ("Go back to a parent folder, then reset the path to Photos.",
         "點選上層資料夾，再重設路徑回到「相片」。", "点击上级文件夹，再重置路径回到“照片”。"),
        ("Keep the full path in your model. Update the current index to show just the path to the selected folder.",
         "在模型中保留完整路徑，更新目前索引即可顯示通往所選資料夾的路徑。",
         "在模型中保留完整路径，更新当前索引即可显示通往所选文件夹的路径。"),
        {
            "labels": ("Path components, starting with the root.", "從根目錄開始的各層名稱。", "从根目录开始的各层名称。"),
            "current": ("Zero-based index of the current location.", "目前位置的索引，從 0 開始。", "当前位置的索引，从 0 开始。"),
            "pick": ("Map a destination index to a message.", "將目的地索引轉成訊息。", "将目标位置索引转为消息。"),
        },
    ),
    (
        "Pagination", "pagination", "widgets", "pagination",
        ("Jump to a page or move one page at a time with the arrows.",
         "點選頁碼直接跳頁，或用箭頭逐頁瀏覽。", "点击页码直接跳页，或用箭头逐页浏览。"),
        ("Page numbers start at 1. Store the chosen page in update and use it to load the matching records.",
         "頁碼從 1 開始。在 update 儲存所選頁碼，再載入該頁的資料。",
         "页码从 1 开始。在 update 中保存所选页码，再加载该页的数据。"),
        {
            "page": ("Current page, starting at 1.", "目前頁碼，從 1 開始。", "当前页码，从 1 开始。"),
            "total": ("Number of pages.", "總頁數。", "总页数。"),
            "lang": ("Locale for the page controls.", "分頁控制項使用的語言。", "分页控件使用的语言。"),
            "pick": ("Map the requested page number to a message.", "將目標頁碼轉成訊息。", "将目标页码转为消息。"),
        },
    ),
    (
        "Stepper", "stepper", "forms", "stepper",
        ("Adjust the quantity from 1 to 9. Each end disables its own button.",
         "將數量調整為 1 到 9，達到上下限時對應的按鈕會停用。", "将数量调整为 1 到 9，达到上下限时对应的按钮会禁用。"),
        ("Store the number from change directly in your model. The stepper calculates the next value for you.",
         "步進器會計算下一個數值。直接將 change 傳回的數字存入模型即可。",
         "步进器会计算下一个数值。直接将 change 返回的数字存入模型即可。"),
        {
            "value": ("Current integer value.", "目前的整數值。", "当前的整数值。"),
            "min": ("Lowest allowed value, inclusive.", "允許的最小值。", "允许的最小值。"),
            "max": ("Highest allowed value, inclusive.", "允許的最大值。", "允许的最大值。"),
            "lang": ("Locale for the decrease and increase buttons.", "減少與增加按鈕的語言。", "减少和增加按钮的语言。"),
            "change": ("Map the next value to a message.", "將新數值轉成訊息。", "将新数值转为消息。"),
        },
    ),
    (
        "Rating", "rating", "forms", "rating",
        ("Choose a star rating with the pointer or arrow keys.",
         "點選星星或使用方向鍵評分。", "点击星星或使用方向键评分。"),
        ("Use 0 for an unrated item. In update, store choice.index as the score and call choice.focus(mut cmds) to move focus.",
         "用 0 表示尚未評分。在 update 將 choice.index 存為分數，再呼叫 choice.focus(mut cmds) 移動焦點。",
         "用 0 表示尚未评分。在 update 中将 choice.index 保存为分数，再调用 choice.focus(mut cmds) 移动焦点。"),
        {
            "value": ("Number of filled stars, from 0 to 5.", "填滿的星星數量，範圍為 0 到 5。", "填充的星星数量，范围为 0 到 5。"),
            "lang": ("Locale for accessible star labels.", "供螢幕閱讀器朗讀的星級標籤語言。", "供屏幕阅读器朗读的星级标签语言。"),
            "pick": ("The index is the score from 1 to 5. The ID identifies the star to focus.",
                     "索引代表 1 到 5 的分數，識別碼指向要聚焦的星星。", "索引代表 1 到 5 的分数，标识符指向要聚焦的星星。"),
        },
    ),
    (
        "SearchField", "search-field", "forms", "search_field",
        ("Filter files as you type. Enter chooses the first match and Escape clears the query.",
         "輸入文字篩選檔案。按 Enter 選取第一筆結果，按 Esc 清空搜尋框。",
         "输入文字筛选文件。按 Enter 选择第一条结果，按 Esc 清空搜索框。"),
        ("Apply edits with s.query.apply_change. On clear, call s.query.set(\"\") and cmds.focus(id). Your app decides how to filter and submit results.",
         "用 s.query.apply_change 套用編輯。清除時呼叫 s.query.set(\"\") 和 cmds.focus(id)。由應用程式決定如何篩選及送出結果。",
         "用 s.query.apply_change 应用编辑。清除时调用 s.query.set(\"\") 和 cmds.focus(id)。由应用决定如何筛选及提交结果。"),
        {
            "hint": ("Placeholder and accessible name.", "預留文字與無障礙名稱。", "占位文字和无障碍名称。"),
            "model": ("Search text, selection and IME composition.", "搜尋文字、選取範圍與輸入法組字狀態。", "搜索文本、选区和输入法组字状态。"),
            "lang": ("Locale for the clear button.", "清除按鈕的語言。", "清除按钮的语言。"),
            "submit": ("Message for Enter after composition finishes.", "完成組字後按 Enter 送出的訊息。", "完成组字后按 Enter 发送的消息。"),
            "clear": ("Wrap the input's focus ID in a clear message.", "將輸入框的焦點識別碼包裝成清除訊息。", "将输入框的焦点标识符封装为清除消息。"),
            "edit": ("Convert each field change into a message.", "將每次文字變更轉成訊息。", "将每次文本更改转为消息。"),
        },
    ),
    (
        "TagGroup", "tag-group", "forms", "tag_group",
        ("Combine several tags or turn each one off independently.",
         "同時選取多個標籤，也能逐一取消。", "同时选择多个标签，也能逐一取消。"),
        ("Keep one Boolean per label in the same order. Toggle just the flag at the index returned by pick.",
         "依標籤順序儲存各自的布林值。只切換 pick 傳回的索引所對應的值。",
         "按标签顺序保存各自的布尔值。只切换 pick 返回的索引所对应的值。"),
        {
            "labels": ("Short tag names in display order.", "依顯示順序排列的標籤簡稱。", "按显示顺序排列的标签简称。"),
            "selected": ("One selection flag for each tag.", "每個標籤的選取狀態。", "每个标签的选中状态。"),
            "pick": ("Map a zero-based tag index to a message.", "將從 0 開始的標籤索引轉成訊息。", "将从 0 开始的标签索引转为消息。"),
        },
    ),
    (
        "Accordion", "accordion", "forms", "accordion",
        ("Open a question to read its answer. Select it again to collapse it.",
         "點選問題展開答案，再點一次即可收合。", "点击问题展开答案，再点一次即可收起。"),
        ("Store the option returned by pick. A single optional index lets you open one section at a time or close them all.",
         "儲存 pick 回傳的選擇性索引，即可一次展開一個區段或全部收合。",
         "保存 pick 返回的可选索引，即可一次展开一个区段或全部收起。"),
        {
            "titles": ("Section headings in display order.", "依顯示順序排列的區段標題。", "按显示顺序排列的区段标题。"),
            "details": ("Body text paired with each heading.", "各標題對應的內文。", "各标题对应的正文。"),
            "open": ("Use .Some(index) for a zero-based index or .None to collapse all.",
                     "以 .Some(index) 指定從 0 開始的索引，或用 .None 全部收合。", "用 .Some(index) 指定从 0 开始的索引，或用 .None 全部收起。"),
            "pick": ("Map the next open state to a message.", "將新的展開狀態轉成訊息。", "将新的展开状态转为消息。"),
        },
    ),
    (
        "Tabs", "tabs", "forms", "tabs",
        ("Switch mailboxes with a click or the arrow keys.",
         "點選分頁標籤或使用方向鍵切換信箱。", "点击选项卡或使用方向键切换邮箱。"),
        ("Store choice.index and call choice.focus(mut cmds) in update. Draw the corresponding panel below the tabs and keep its state in your model.",
         "在 update 儲存 choice.index 並呼叫 choice.focus(mut cmds)。在標籤列下方繪製對應面板，將面板狀態保留在模型中。",
         "在 update 中保存 choice.index 并调用 choice.focus(mut cmds)。在选项卡下方绘制对应面板，将面板状态保留在模型中。"),
        {
            "labels": ("One label per panel.", "每個面板的標籤。", "每个面板的标签。"),
            "selected": ("Zero-based index of the active tab.", "目前標籤的索引，從 0 開始。", "当前选项卡的索引，从 0 开始。"),
            "pick": ("Wrap the new index and focus ID in a message.", "將新索引和焦點識別碼轉成訊息。", "将新索引和焦点标识符转为消息。"),
        },
    ),
    (
        "SwatchPicker", "swatch-picker", "showcase", "swatch_picker",
        ("Pick a color with a click or the arrow keys and read its hex value.",
         "點選色票或用方向鍵選色，查看對應的十六進位色碼。", "点击色板或使用方向键选色，查看对应的十六进制色值。"),
        None,
        {
            "colors": ("Swatch colors in display order.", "按顯示順序排列的顏色。", "按显示顺序排列的颜色。"),
            "labels": ("An accessible name for each color.", "每個顏色的無障礙名稱。", "每种颜色的无障碍名称。"),
            "selected": ("Zero-based index of the chosen color.", "已選顏色的索引，從 0 開始。", "所选颜色的索引，从 0 开始。"),
            "pick": ("Map the selection to a message carrying RadioPick.", "將選取結果轉為帶有 RadioPick 的訊息。", "将选择结果转为带有 RadioPick 的消息。"),
        },
    ),
    (
        "Kbd", "kbd", "showcase", "kbd",
        ("Switch between Windows and macOS shortcut labels.",
         "切換 Windows 和 macOS 的快捷鍵標示。", "切换 Windows 和 macOS 的快捷键标签。"),
        None,
        {
            "keys": ("Key names in reading order, one per keycap.", "依閱讀順序排列的按鍵名稱，每個鍵帽一個。", "按阅读顺序排列的按键名称，每个键帽一个。"),
        },
    ),
    (
        "StatCard", "stat-card", "showcase", "stat_card",
        ("Compare active users and weekly changes across two weeks.",
         "切換兩週的活躍使用者人數，查看各週增減幅度。", "切换两周的活跃用户人数，查看每周的变化幅度。"),
        None,
        {
            "spec": ("StatSpec requires title and value. Set change to show a badge and tone for its color. The default tone is .Info.",
                     "StatSpec 必須提供 title 和 value。設定 change 即可顯示徽章，tone 控制顏色，預設為 .Info。",
                     "StatSpec 必须提供 title 和 value。设置 change 即可显示徽章，tone 控制颜色，默认为 .Info。"),
        },
    ),
    (
        "EmptyState", "empty-state", "showcase", "empty_state",
        ("Add a sample file and remove it to return to the empty view.",
         "新增範例檔案，再將它移除以回到空白狀態。", "添加示例文件，再将它移除以返回空状态。"),
        None,
        {
            "title": ("Short heading explaining what is missing.", "簡短說明目前缺少什麼。", "简要说明当前缺少什么。"),
            "detail": ("A suggested next action.", "建議的下一步操作。", "建议的下一步操作。"),
        },
    ),
    (
        "Skeleton", "skeleton", "showcase", "skeleton",
        ("Switch between a loading placeholder and the finished profile.",
         "在載入中的骨架畫面和完整個人資料之間切換。", "在加载中的骨架屏和完整个人资料之间切换。"),
        None,
        {
            "lines": ("Number of placeholder lines beside the avatar. Zero hides the skeleton.", "頭像旁的佔位行數。設為 0 時隱藏骨架畫面。", "头像旁的占位行数。设为 0 时隐藏骨架屏。"),
        },
    ),
    (
        "ProgressTracker", "progress-tracker", "showcase", "progress_tracker",
        ("Follow account setup from the first step to completion, then reset it.",
         "逐步完成帳戶設定，再重設流程。", "逐步完成账户设置，再重置流程。"),
        None,
        {
            "labels": ("Step names in completion order.", "依完成順序排列的步驟名稱。", "按完成顺序排列的步骤名称。"),
            "current": ("Zero-based active step. Earlier steps are complete.", "目前步驟的索引，從 0 開始。之前的步驟會標為完成。", "当前步骤的索引，从 0 开始。之前的步骤会标记为完成。"),
        },
    ),
    (
        "ButtonGroup", "button-group", "patterns", "button_group",
        ("Zoom out, reset the scale or zoom in with three connected buttons.",
         "用一組相連的按鈕縮小、重設或放大文字。", "用一组相连的按钮缩小、重置或放大文字。"),
        None,
        {
            "labels": ("Command names in display order.", "依顯示順序排列的指令名稱。", "按显示顺序排列的命令名称。"),
            "press": ("Map the zero-based command index to a message.", "將從 0 開始的指令索引轉為訊息。", "将从 0 开始的命令索引转为消息。"),
        },
    ),
    (
        "Listbox", "listbox", "patterns", "listbox",
        ("Choose a text size with a click, the arrow keys, Home or End.",
         "點選項目或使用方向鍵、Home、End 選取文字大小。", "点击选项或使用方向键、Home、End 选择文字大小。"),
        None,
        {
            "labels": ("One name per option.", "每個選項的名稱。", "每个选项的名称。"),
            "selected": ("Zero-based index of the active option.", "選項索引，從 0 開始。", "选项索引，从 0 开始。"),
            "pick": ("Map a RadioPick to a selection message.", "將 RadioPick 轉為選取訊息。", "将 RadioPick 转为选择消息。"),
        },
    ),
    (
        "TimePicker", "time-picker", "patterns", "time_picker",
        ("Adjust the hour and minute of a daily reminder independently.",
         "分別調整每日提醒的小時和分鐘。", "分别调整每日提醒的小时和分钟。"),
        None,
        {
            "minutes": ("Minutes since midnight, wrapped to a 24-hour day.", "從午夜起算的分鐘數，以 24 小時循環。", "从午夜起算的分钟数，以 24 小时循环。"),
            "lang": ("Locale for the four button names.", "四個按鈕名稱的語言。", "四个按钮名称的语言。"),
            "pick": ("Map the new time in minutes to a message.", "將新時間的分鐘數轉為訊息。", "将新时间的分钟数转为消息。"),
        },
    ),
    (
        "AvatarGroup", "avatar-group", "patterns", "avatar_group",
        ("Expand a group of initials to reveal the remaining members.",
         "展開頭像群組，查看其餘成員的姓名縮寫。", "展开头像组，查看其余成员的姓名缩写。"),
        None,
        {
            "names": ("Member names in priority order.", "依優先順序排列的成員姓名。", "按优先顺序排列的成员姓名。"),
            "limit": ("Maximum avatars before the overflow count.", "顯示剩餘人數前，最多顯示幾個頭像。", "显示剩余人数前，最多显示几个头像。"),
        },
    ),
    (
        "Banner", "banner", "patterns", "banner",
        ("Dismiss an update announcement and show it again.",
         "關閉更新公告，再次顯示橫幅。", "关闭更新公告，再次显示横幅。"),
        None,
        {
            "text": ("Announcement text.", "公告內容。", "公告内容。"),
            "tone": ("NoticeTone for the icon and colors.", "以 NoticeTone 指定圖示和顏色。", "用 NoticeTone 指定图标和颜色。"),
            "lang": ("Locale for the dismiss button.", "關閉按鈕的語言。", "关闭按钮的语言。"),
            "close": ("Message sent when the banner is dismissed.", "關閉橫幅時送出的訊息。", "关闭横幅时发送的消息。"),
        },
    ),
    (
        "Collapsible", "collapsible", "patterns", "collapsible",
        ("Expand or hide file details under one heading.",
         "按一下標題來展開或隱藏檔案詳情。", "点击标题展开或隐藏文件详情。"),
        None,
        {
            "title": ("Heading that stays visible.", "持續顯示的標題。", "始终可见的标题。"),
            "detail": ("Content shown while expanded.", "展開時顯示的內容。", "展开时显示的内容。"),
            "open": ("Whether the content is visible.", "是否顯示內容。", "是否显示内容。"),
            "toggle": ("Message sent on header activation.", "觸發標題時送出的訊息。", "触发标题时发送的消息。"),
        },
    ),
    (
        "BarChart", "bar-chart", "insights", "bar_chart",
        ("Compare seven daily task counts across two weeks.",
         "切換兩週的資料，比較每天的任務數。", "切换两周的数据，比较每天的任务数。"),
        None, {"size": PLOT, "values": SERIES},
    ),
    (
        "AreaChart", "area-chart", "insights", "area_chart",
        ("Compare monthly user counts this year and last year.",
         "比較今年和去年每月的使用者人數。", "比较今年和去年每月的用户人数。"),
        None, {"size": PLOT, "values": SERIES},
    ),
    (
        "DonutChart", "donut-chart", "insights", "donut_chart",
        ("Compare file types in personal and team storage.",
         "比較個人與團隊空間中各類檔案的占比。", "比较个人和团队空间中各类文件的占比。"),
        None, {"size": PLOT, "values": SHARES},
    ),
    (
        "Heatmap", "heatmap", "insights", "heatmap",
        ("Explore commit activity across two projects over 48 days.",
         "查看兩個專案在 48 天內的提交活動。", "查看两个项目在 48 天内的提交活动。"),
        None,
        {
            "size": PLOT, "values": SERIES,
            "columns": ("Cells per row. Zero leaves the plot blank.", "每列的格數，設為 0 時不繪製。", "每行的格数，设为 0 时不绘制。"),
        },
    ),
    (
        "Gauge", "gauge", "insights", "gauge",
        ("Change storage usage to move the semicircular meter.",
         "調整儲存空間用量，觀察半圓儀表的變化。", "调整存储空间用量，观察半圆仪表的变化。"),
        None,
        {
            "size": PLOT,
            "value": ("Current reading in the same units as total.", "目前數值，單位與 total 相同。", "当前数值，单位与 total 相同。"),
            "total": ("Reading at the end of the scale.", "刻度上限。", "刻度上限。"),
        },
    ),
    (
        "BreakdownChart", "breakdown-chart", "insights", "breakdown_chart",
        ("Compare time spent on focus work, meetings and admin.",
         "比較專注工作、會議與行政事務各占多少時間。", "比较专注工作、会议和行政事务各占多少时间。"),
        None, {"size": PLOT, "values": SHARES},
    ),
    (
        "DataGrid", "data-grid", "grid", "data_grid",
        ("Sort the table by clicking a column header or pressing Enter on it. Use the arrow keys to move between cells.",
         "點選欄位標題或在標題上按 Enter 排序，使用方向鍵在儲存格間移動。",
         "点击列标题或在标题上按 Enter 排序，使用方向键在单元格间移动。"),
        None,
        {
            "columns": ("Give each GridColumn a label. Set numeric to true for right alignment and numeric sorting, or sortable to false to disable sorting.",
                        "為每個 GridColumn 設定 label。將 numeric 設為 true 可靠右對齊並按數值排序，將 sortable 設為 false 可停用排序。",
                        "为每个 GridColumn 设置 label。将 numeric 设为 true 可右对齐并按数值排序，将 sortable 设为 false 可禁用排序。"),
            "cells": ("Pass one flat list in row order. Missing values in the last row appear blank.",
                      "依列將資料放入同一份清單，最後一列缺少的儲存格會留白。",
                      "按行将数据放入同一份列表，最后一行缺少的单元格会留空。"),
            "state": ("GridState tracks the active column and sort order. selected is the original zero-based row index, even after sorting.",
                      "GridState 記錄目前欄位與排序方式。排序後 selected 仍為原始資料的列索引，從 0 開始。",
                      "GridState 记录当前列和排序方式。排序后 selected 仍为原始数据的行索引，从 0 开始。"),
            "pick": ("Map each GridPick to a message for sorting, selection or keyboard navigation.",
                     "將 GridPick 轉為訊息，處理排序、選取與鍵盤導覽。", "将 GridPick 转为消息，处理排序、选择和键盘导航。"),
        },
    ),
    (
        "LoadingButton", "loading-button", "loading", "loading_button",
        ("Try a simulated download. Only the selected file shows progress. The other buttons stay in place until it finishes.",
         "試試模擬下載。只有選取的檔案會顯示進度，其他按鈕留在原位，等下載完成後即可使用。",
         "试试模拟下载。只有选中的文件会显示进度，其他按钮留在原位，等下载完成后即可使用。"),
        None,
        {
            "text": ("Label shown when ready or disabled.", "可用或停用時顯示的文字。", "可用或禁用时显示的文字。"),
            "working": ("Label beside the spinner. The button reserves space for both states.",
                        "載入指示器旁的文字。按鈕會預留兩種狀態所需的寬度。", "加载指示器旁的文字。按钮会预留两种状态所需的宽度。"),
            "state": ("Use .Ready to accept input, .Busy for the active job and .Disabled for actions that must wait.",
                      "用 .Ready 接受操作、.Busy 標示執行中的工作、.Disabled 停用需等待的操作。",
                      "用 .Ready 接受操作、.Busy 标记正在执行的任务、.Disabled 禁用需等待的操作。"),
            "tone": ("Choose .Primary, .Plain, .Quiet or .Danger.", "可選 .Primary、.Plain、.Quiet 或 .Danger。", "可选 .Primary、.Plain、.Quiet 或 .Danger。"),
            "msg": ("Message to start the job when the button is ready.", "按鈕可用時，按下後送出此訊息以開始工作。", "按钮可用时，按下后发送此消息以开始任务。"),
            "context": ("Optional text appended to the accessible name, such as a filename for repeated Download buttons.",
                        "選填。附加在無障礙名稱後的文字，例如用檔名區分多個下載按鈕。", "可选。附加在无障碍名称后的文字，例如用文件名区分多个下载按钮。"),
        },
    ),
    (
        "Spinner", "spinner", "loading", "spinner",
        ("Pause and resume a simulated sync. With reduced motion, the indicator stays still and the text shows what’s happening.",
         "暫停或繼續模擬同步。開啟減少動態效果時，指示器會保持靜止，文字仍會顯示同步狀態。",
         "暂停或继续模拟同步。开启减少动态效果时，指示器会保持静止，文字仍会显示同步状态。"),
        None,
        {
            "label": ("Visible description of the task. Use an empty string if nearby text already describes it.",
                      "說明目前工作的文字。若旁邊已有說明，可傳入空字串。", "说明当前任务的文字。若旁边已有说明，可传入空字符串。"),
        },
    ),
    (
        "AdvancedGrid", "advanced-grid", "advanced_grid", "advanced_grid",
        ("Search 1,000 files, edit names and sizes, or select a range. Choose Details for custom cells and pinned groups. Drag a row by its grip before sorting.",
         "搜尋 1,000 個檔案、編輯檔名或大小，或跨欄選取儲存格。切換到「詳細資料」可查看自訂儲存格和置頂分組標題，未排序時可用把手拖曳整列。",
         "搜索 1,000 个文件、编辑文件名或大小，或跨列选中单元格。切换到“详细信息”可查看自定义单元格和置顶分组标题，未排序时可用手柄拖动整行。"),
        None,
        {
            "model": ("Keep dracula.GridModel.new() in your app state. Call replace with columns and row-major cells. Use stable GridColumn IDs to save column_settings() and restore_columns(settings). Set editable on cells that accept changes, fixed to lock a column, or row_header for whole rows. Use paginate(25) for 25 rows per page or paginate(0) for a single scrolling list.",
                      "將 dracula.GridModel.new() 存入應用程式狀態。呼叫 replace 傳入欄位和逐列排列的儲存格。為 GridColumn 指定固定 ID，使用 column_settings() 儲存版面，並以 restore_columns(settings) 還原。editable 開放編輯，fixed 鎖定位置與寬度，row_header 選取整列。用 paginate(25) 設定每頁 25 列，或用 paginate(0) 關閉分頁。",
                      "将 dracula.GridModel.new() 存入应用状态。调用 replace 传入列和逐行排列的单元格。为 GridColumn 指定固定 ID，使用 column_settings() 保存布局，再以 restore_columns(settings) 恢复。editable 允许编辑，fixed 锁定位置和宽度，row_header 选中整行。用 paginate(25) 设置每页 25 行，或用 paginate(0) 关闭分页。"),
            "spec": ("Set content_width above width to scroll horizontally. frozen pins the first few displayed columns when space allows. Enable reorderable for column dragging, movable_rows for unsorted row grips, and ranges for cell selection. Use set_row_heights and set_sections on the model for grouped records. filter_col uses the original zero-based column index.",
                     "將 content_width 設為大於 width 即可水平捲動。空間足夠時，frozen 會固定畫面左側指定數量的欄位。開啟 reorderable 可拖曳欄標題，movable_rows 可在未排序時換列，ranges 可選取儲存格範圍。用 set_row_heights 和 set_sections 設定列高與分組。filter_col 使用從 0 開始的原始欄位索引。",
                     "将 content_width 设为大于 width 即可横向滚动。空间足够时，frozen 会固定画面左侧指定数量的列。开启 reorderable 可拖动列标题，movable_rows 可在未排序时移动行，ranges 可选中单元格区域。用 set_row_heights 和 set_sections 设置行高与分组。filter_col 使用从 0 开始的原始列索引。"),
            "change": ("For continuous edge scrolling, pass GridChange to dracula.update_grid_with and map timer messages back to this grid. With ranges enabled, Ctrl+A or ⌘A selects the page. Ctrl+C or ⌘C sends .Copy(text) with tab-separated values for your app to write to the clipboard.",
                       "將 GridChange 傳給 dracula.update_grid_with，並將計時器事件傳回同一表格，即可在拖曳至邊緣時連續捲動。開啟 ranges 後，按 Ctrl+A 或 ⌘A 可選取整頁，按 Ctrl+C 或 ⌘C 會送出 .Copy(text)，由應用程式將以 Tab 分隔的資料寫入剪貼簿。",
                       "将 GridChange 传给 dracula.update_grid_with，并将计时器事件传回同一表格，拖动到边缘即可连续滚动。开启 ranges 后，按 Ctrl+A 或 ⌘A 可选中整页，按 Ctrl+C 或 ⌘C 会发送 .Copy(text)，由应用将以制表符分隔的数据写入剪贴板。"),
        },
    ),
]


# The native Daybook example composes several controls per page. Keep the
# smaller snippets in select_example order, after the original gallery IDs.
THEME_PALETTE = ("Theme palette from a.theme().palette(lang).",
                 "透過 a.theme().palette(lang) 取得色盤。", "通过 a.theme().palette(lang) 获取调色板。")
DATE = ("Date to select and display.", "目前選取的日期。", "当前选中的日期。")
PICK_DATE = ("Store pick.date and call pick.focus(mut cmds) in update.",
             "在 update 儲存 pick.date 並呼叫 pick.focus(mut cmds)。", "在 update 保存 pick.date 并调用 pick.focus(mut cmds)。")
TOGGLE = ("Message for toggling completion.", "切換完成狀態的訊息。", "切换完成状态的消息。")
PLACEHOLDER = ("Placeholder and accessible name.", "提示文字與無障礙名稱。", "提示文字与无障碍名称。")
DAYBOOK = [
    ("chat-bubble", "conversation", ("Chat bubble", "對話氣泡", "对话气泡"),
     ("Compare a sent message with the reply.", "比較送出的訊息和回覆。", "比较发出的消息和回复。"),
     ("Use one stable key per message, including while text streams in.",
      "串流更新文字時也要保留每則訊息的鍵。", "流式更新文字时也要保留每条消息的键。"),
     'dracula.chat_bubble(mut v, p, "ask", "When are we free?", .User, width)\n'
     'dracula.chat_bubble(mut v, p, "reply", "Thursday after lunch.", .Assistant, width)',
     {"text": ("Message text.", "訊息內容。", "消息内容。"),
      "side": ("Use .User or .Assistant.", "可選 .User 或 .Assistant。", "可选 .User 或 .Assistant。"),
      "width": ("Available column width in points.", "內容欄可用寬度，單位為點。", "内容栏可用宽度，单位为点。")}),
    ("activity-log", "conversation", ("Activity log", "活動記錄", "活动记录"),
     ("Open the summary to see which files were read.", "展開摘要查看讀取過的檔案。", "展开摘要查看读取过的文件。"),
     ("Toggle s.details on .Details. Keep each turn’s disclosure state separate.",
      "收到 .Details 時切換 s.details，每輪對話各自記錄展開狀態。", "收到 .Details 时切换 s.details，每轮对话单独记录展开状态。"),
     'dracula.activity_log(mut v, p, "log", "Read 2 files",\n'
     '    ["src/calendar.ts", "src/calendar.test.ts"], s.details, .Details)',
     {"summary": ("Disclosure label.", "展開按鈕標籤。", "展开按钮标签。"),
      "steps": ("Steps in display order.", "依序顯示的步驟。", "按顺序显示的步骤。"),
      "open": ("Whether details are visible.", "是否顯示詳細資料。", "是否显示详情。"),
      "toggle": ("Message sent on activation.", "切換時送出的訊息。", "切换时发出的消息。")}),
    ("task-list", "conversation", ("Task list", "任務清單", "任务列表"),
     ("Advance the workflow and watch the completed count.", "推進流程並查看完成數量。", "推进流程并查看完成数量。"),
     ("Update each ChatTask as work progresses. Only .Done counts toward completion.",
      "隨進度更新 ChatTask，只有 .Done 計入完成數。", "随进度更新 ChatTask，只有 .Done 计入完成数。"),
     'dracula.task_list(mut v, p, "tasks", [\n'
     '    dracula.ChatTask { label: "Read the brief", state: .Done },\n'
     '    dracula.ChatTask { label: "Draft the notes", state: .Running },\n'
     '    dracula.ChatTask { label: "Check the dates" }\n])',
     {"tasks": ("Tasks with .Pending, .Running, .Done or .Failed state.",
                "任務狀態為 .Pending、.Running、.Done 或 .Failed。", "任务状态为 .Pending、.Running、.Done 或 .Failed。")}),
    ("approval-card", "conversation", ("Approval card", "核准卡", "审批卡"),
     ("Review a line change and decide whether to allow it.", "檢視逐行差異，決定是否允許修改。", "查看逐行差异，决定是否允许修改。"),
     ("The preview only records a decision. Validate the pending change in your app before applying it.",
      "預覽只記錄決定。套用前請在應用程式驗證待處理的變更。", "预览仅记录决定。应用前请在应用中验证待处理的更改。"),
     'dracula.approval_card(mut v, p, "edit", "Apply this edit?", "src/theme.ts", [\n'
     '    dracula.DiffLine { kind: .Removed, number: 9, text: "radius = 8" },\n'
     '    dracula.DiffLine { kind: .Added, number: 9, text: "radius = 12" }\n'
     ']) { answer => .Decide(answer) }',
     {"title": ("Prompt to review.", "核准提示。", "审批提示。"),
      "file": ("Display path.", "顯示的路徑。", "显示的路径。"),
      "lines": ("Context, added and removed lines.", "前後文、新增和刪除的行。", "上下文、新增和删除的行。"),
      "decide": ("Map .Reject or .AllowOnce to a message.", "將 .Reject 或 .AllowOnce 轉為訊息。", "将 .Reject 或 .AllowOnce 转为消息。")}),
    ("question-card", "conversation", ("Question card", "提問卡", "提问卡"),
     ("Pick one answer with the mouse or arrow keys.", "使用滑鼠或方向鍵選擇答案。", "使用鼠标或方向键选择答案。"),
     ("Store .Some(pick.index) and call pick.focus(mut cmds) in update.",
      "在 update 儲存 .Some(pick.index) 並呼叫 pick.focus(mut cmds)。", "在 update 保存 .Some(pick.index) 并调用 pick.focus(mut cmds)。"),
     'dracula.question_card(mut v, p, "where", "Where should I save it?",\n'
     '    ["This device", "Shared folder"], s.choice) { pick => .Choose(pick) }',
     {"question": ("Question above the answers.", "選項上方的問題。", "选项上方的问题。"),
      "answers": ("Options in display order.", "依序顯示的選項。", "按顺序显示的选项。"),
      "selected": ("Zero-based index or .None.", "從零起算的索引或 .None。", "从零开始的索引或 .None。"),
      "pick": ("Map RadioPick to a message.", "將 RadioPick 轉為訊息。", "将 RadioPick 转为消息。")}),
    ("composer", "command_bar", ("Message composer", "訊息輸入列", "消息输入栏"),
     ("Write a reply and send it within this preview.", "撰寫回覆並在預覽內送出。", "撰写回复并在预览中发送。"),
     ("Apply .Edit to the draft. On .Send, copy the text before clearing it.",
      "將 .Edit 套用至草稿。收到 .Send 時先複製文字，再清空草稿。", "将 .Edit 应用于草稿。收到 .Send 时先复制文字，再清空草稿。"),
     'dracula.composer(mut v, p, "reply", "Write a reply", s.draft) { move e => .Compose(move e) }',
     {"hint": PLACEHOLDER, "draft": ("Editable text state.", "文字編輯狀態。", "文字编辑状态。"),
      "send": ("Map ComposerEvent to a message.", "將 ComposerEvent 轉為訊息。", "将 ComposerEvent 转为消息。")}),
    ("command-bar", "command_bar", ("Command bar", "指令列", "命令栏"),
     ("Filter commands and run a local action.", "篩選指令並執行本機操作。", "筛选命令并执行本地操作。"),
     ("Handle .Run and .Dismiss in update. Pass other events to CommandBar.apply.",
      "在 update 處理 .Run 和 .Dismiss，其他事件交給 CommandBar.apply。", "在 update 处理 .Run 和 .Dismiss，其他事件交给 CommandBar.apply。"),
     'dracula.command_bar(mut v, p, "search", "Find a command", s.commands, [\n'
     '    dracula.CommandItem { id: 1, title: "Files", icon: .Document },\n'
     '    dracula.CommandItem { id: 2, title: "Settings", icon: .Gear }\n'
     ']) { move e => .Command(move e) }',
     {"hint": PLACEHOLDER, "bar": ("Query and active result.", "查詢與目前結果。", "查询和当前结果。"),
      "items": ("Commands with stable IDs.", "具有固定 ID 的指令。", "具有固定 ID 的命令。"),
      "send": ("Map CommandEvent to a message.", "將 CommandEvent 轉為訊息。", "将 CommandEvent 转为消息。")}),
    ("week-strip", "planner", ("Week strip", "週進度列", "周进度栏"),
     ("Choose a day and compare seven progress rings.", "選擇日期並比較一週的進度環。", "选择日期并比较一周的进度环。"),
     ("Supply new progress values when the selected week changes.", "切換週次後更新進度值。", "切换周次后更新进度值。"),
     'dracula.week_strip(mut v, p, "week", s.date,\n'
     '    [0.9, 1.0, 0.35, 0.5, 0.2, 0.0, 0.0]) { pick => .Date(pick) }',
     {"selected": DATE, "progress": ("Monday to Sunday, each from 0 to 1.", "週一至週日，每日為 0 到 1。", "周一至周日，每日为 0 到 1。"), "pick": PICK_DATE}),
    ("calendar", "planner", ("Calendar", "月曆", "月历"),
     ("Browse months and compare the workload by day.", "切換月份並比較每日工作量。", "切换月份并比较每日工作量。"),
     ("Use dracula.calendar_compact with the same arguments in a short pane.",
      "較矮的面板可改用參數相同的 dracula.calendar_compact。", "较矮的面板可改用参数相同的 dracula.calendar_compact。"),
     'dracula.calendar(mut v, p, "month", s.date, [0.2, 0.8, 0.4]) { pick => .Date(pick) }',
     {"selected": DATE, "levels": ("Load from 0 to 1 starting at day one.", "從每月一日起的工作量，範圍 0 到 1。", "从每月一日开始的工作量，范围 0 到 1。"), "pick": PICK_DATE}),
    ("task-row", "planner_tasks", ("Task row", "任務列", "任务行"),
     ("Check off a task or reopen it.", "將任務標為完成或重新開啟。", "将任务标为完成或重新打开。"),
     ("Use a distinct key and message for each task.", "每項任務使用不同的鍵和訊息。", "每项任务使用不同的键和消息。"),
     'dracula.task_row(mut v, p, "draft", "Draft the intro", s.done[0], .Task(0))',
     {"title": ("Task description.", "任務內容。", "任务内容。"), "done": ("Current completion state.", "目前完成狀態。", "当前完成状态。"), "msg": TOGGLE}),
    ("agenda-row", "planner_tasks", ("Agenda row", "行程列", "日程行"),
     ("Review an appointment and mark it complete.", "查看行程並標為完成。", "查看日程并标为完成。"),
     ("Format time and detail for the user’s locale.", "依使用者語言設定時間和詳細資料格式。", "按用户语言设置时间和详情格式。"),
     'dracula.agenda_row(mut v, p, "review", dracula.AgendaItem {\n'
     '    time: "13:00", title: "Design review", detail: "30 min", done: s.done[1]\n}, .Task(1))',
     {"item": ("Time, title, detail and completion.", "時間、標題、說明與完成狀態。", "时间、标题、说明与完成状态。"), "msg": TOGGLE}),
    ("duration-picker", "planner_tasks", ("Duration picker", "時長選擇器", "时长选择器"),
     ("Choose how long to reserve for a task.", "選擇任務所需時間。", "选择任务所需时间。"),
     ("Store the selected minutes in update.", "在 update 儲存所選分鐘數。", "在 update 保存所选分钟数。"),
     'dracula.duration_picker(mut v, p, "length", [15, 30, 60], s.minutes) { n => .Duration(n) }',
     {"minutes": ("Positive minute values.", "大於零的分鐘數。", "大于零的分钟数。"),
      "selected": ("Selected duration in minutes.", "所選時長，單位為分鐘。", "所选时长，单位为分钟。"),
      "pick": ("Map minutes to a message.", "將分鐘數轉為訊息。", "将分钟数转为消息。")}),
    ("usage-ring", "planner_tasks", ("Usage ring", "用量環", "用量环"),
     ("Compare two resources as their usage changes.", "比較兩項資源的用量變化。", "比较两项资源的用量变化。"),
     ("Use a short resource name in the center of the ring.", "環形中央使用簡短的資源名稱。", "环形中央使用简短的资源名称。"),
     'dracula.usage_ring(mut v, p, "cpu", "CPU", 0.62, p.warning)',
     {"label": ("Resource name.", "資源名稱。", "资源名称。"),
      "ratio": ("Usage from 0 to 1.", "用量範圍為 0 到 1。", "用量范围为 0 到 1。"),
      "ink": ("Ring color.", "進度環顏色。", "进度环颜色。")}),
]


def match_arms(filename, function, expression, *, partial=False):
    """Read the cases of one gallery match, preserving Blood's multiline raw strings."""
    text = (GALLERY / filename).read_text(encoding="utf-8")
    start = text.index(f"fn {function}(")
    # A raw snippet can itself contain a closing brace at column zero.
    # Find the end of the enclosing match and function together.
    end = text.index("\n    }\n}\n", start)
    pairs = re.findall(r"^\s*\.(\w+)\s*=>\s*" + expression, text[start:end], re.M | re.S)
    result = dict(pairs)
    if len(result) != len(pairs) or (not partial and result.keys() != {entry[0] for entry in ENTRIES}):
        raise ValueError(f"Update ENTRIES to match the cases in {filename} / {function}")
    return result


def declaration(path, function):
    """Read simple signatures used by this catalog. Reject drift instead of guessing."""
    text = (ROOT / path).read_text(encoding="utf-8")
    match = re.search(r"^pub fn " + re.escape(function) + r"<\w+(?:: std\.Storable)?>\((.*?)\)(?: -> [\w.]+)? \{", text, re.M | re.S)
    if not match:
        raise ValueError(f"Missing signature for {function} in {path}")
    result = {}
    for param in match[1].strip().rstrip(",").split(","):
        name, type_ = param.split(":", 1)
        result[name.split()[-1]] = type_.split("=", 1)[0].strip()
    signature = match[0].removesuffix(" {")
    return result, 1 + text.count("\n", 0, match.start()), signature


def catalog():
    snippets = match_arms("inspector.blood", "snippet", r'r#"(.*?)"#')
    labels = match_arms("cards.blood", "item_name", r"dracula\.tr\(lang,\s*(.*?)\)")
    # A missing web override reuses a single-item arm from the desktop inspector.
    string = r'"(?:[^"\\]|\\.)*"'
    hints = match_arms("inspector.blood", "hint", rf"dracula\.tr\(lang,\s*({string},\s*{string},\s*{string})\)", partial=True)
    names = {item: json.loads("[" + values + "]") for item, values in labels.items()}
    entries = ENTRIES.copy()
    for slug, module, name, summary, hint, code, descriptions in DAYBOOK:
        names[slug] = name
        snippets[slug] = code
        entries.append((slug, slug, module, slug.replace("-", "_"), summary, hint,
                        {"p": THEME_PALETTE, **descriptions}))
    for item, slug, module, function, summary, hint, descriptions in entries:
        if hint is None:
            hint = json.loads("[" + hints[item] + "]")
        name = names[item]
        source = f"pkg/dracula/{module}.blood"
        types, line, signature = declaration(source, function)
        docs = {**COMMON, **descriptions}
        if descriptions.keys() - types.keys() or types.keys() - docs.keys():
            raise ValueError(f"Update the parameter descriptions for {function}")
        params = [{"name": key, "type": typ, "description": docs[key]} for key, typ in types.items()]
        for translations in (name, summary, hint, *(docs[key] for key in types)):
            if len(translations) != 3 or not all(translations):
                raise ValueError(f"Missing translation for {item}")
        yield dict(id=slug, name=name, summary=summary, hint=hint, code=snippets[item],
                   **({"aliases": SEARCH_ALIASES[slug]} if slug in SEARCH_ALIASES else {}),
                   fn=f"dracula.{function}", signature=signature, params=params,
                   daybook=slug in DAYBOOK_IDS, mainOnly=slug in MAIN_ONLY, source=f"{REPO}/blob/main/{source}#L{line}",
                   markdown=SITE + reference_path(slug, 0), preview=f"{SITE}gallery/#{slug}",
                   markdownByLocale={locale: SITE + reference_path(slug, i) for i, locale in enumerate(LOCALES)})


def reference_path(slug, lang):
    prefix = LOCALES[lang] + "/" if lang else ""
    return f"reference/{prefix}{slug}.md"


def reference(item, lang=0, standalone=True):
    """Keep shared setup and state in one place in the full guide."""
    def tr(en, hant, hans):
        return (en, hant, hans)[lang]

    names = item["name"][lang] + " · " + item["name"][0] if lang else " · ".join(dict.fromkeys(item["name"]))
    preview = item["preview"].replace("#", "?lang=" + LOCALES[lang] + "#") if lang else item["preview"]
    demo = tr("Interactive example", "互動範例", "交互示例")
    source = tr("Source", "原始碼", "源代码")
    links = f"[{demo}]({preview}) · [{source}]({item['source']})"
    availability = (tr("`main only`", "僅限 `main`", "仅限 `main`") if item["mainOnly"]
                    else RELEASE + tr(" and ", " 與 ", " 和 ") + "`main`")
    title = f"{names} · {availability}"
    context = ""
    if item["id"] == "toast":
        context = tr("Call this method in `update` on the mutable app.",
                     "在 `update` 中透過可變的 app 呼叫此方法。", "在 `update` 中通过可变的 app 调用此方法。")
    elif item["daybook"]:
        context = tr(
            "In `draw`, `s` is the Daybook model. Handle each message in `update`.",
            "在 `draw` 中，`s` 代表 Daybook 模型。請在 `update` 處理訊息。",
            "在 `draw` 中，`s` 代表 Daybook 模型。请在 `update` 中处理消息。")
    elif standalone:
        context = tr(
            "This is a `draw` excerpt. Use `v` for the view, `p = dracula.palette(app.dark)` for colors "
            "and `s` for the gallery model. Adapt the `Msg` variants and handle them in `update`.",
            "這段 `draw` 範例用 `v` 表示檢視，`p = dracula.palette(app.dark)` 取得色盤，`s` 表示模型。請依應用程式調整 `Msg`，並在 `update` 處理訊息。",
            "这段 `draw` 示例用 `v` 表示视图，`p = dracula.palette(app.dark)` 获取调色板，`s` 表示模型。请根据应用调整 `Msg`，并在 `update` 中处理消息。")
    if standalone:
        title = f"Dracula · {title}"
        if item["mainOnly"]:
            adopt = f"{REPO}/blob/main/docs/" + ("adoption.md" if lang else "adoption.en.md")
            install = tr(
                f"Use the [source package]({adopt}) for this example. The {RELEASE} downloads do not include it.",
                f"此範例需使用[原始碼套件]({adopt})，{RELEASE} 下載版尚未收錄。",
                f"此示例需要使用[源码包]({adopt})，{RELEASE} 下载版尚未收录。")
            install += f"\n\n```sh\ngit clone {REPO}.git\ncd dracula\nblood run daybook.main\n```"
        else:
            package = f"{REPO}/blob/main/docs/package.md"
            install = tr(
                f"Run `dracula gallery` with the [CLI]({SITE}#install) or [add the Git dependency]({package}).",
                f"透過 [CLI]({SITE}#install) 執行 `dracula gallery`，或[加入 Git 相依套件]({package})。",
                f"通过 [CLI]({SITE}#install) 运行 `dracula gallery`，或[添加 Git 依赖]({package})。")
        if item["daybook"]:
            install = install.replace("dracula gallery", "dracula run --example daybook")
        links = f"Blood {BLOOD} · {links}\n\n{install}"
    if context:
        context += "\n\n"
    params = "\n".join(f"- `{p['name']}` (`{p['type']}`) {p['description'][lang]}" for p in item["params"])
    section = "#" if standalone else "###"
    result = f"""{section} {title}

{item['summary'][lang]}

{links}

{section}# {item['fn']}

```blood
{item['signature']}
```

{params}

{section}# {tr("Usage", "用法", "用法")}

{item['hint'][lang]}

{context}```blood
{item['code']}
```
"""
    if standalone:
        desktop = tr("Desktop example", "桌面版範例", "桌面版示例")
        web = tr("WASM example", "WASM 範例", "WASM 示例")
        all_items = tr("All components", "全部元件", "全部组件")
        index = "llms.txt" if not lang else f"llms.{LOCALES[lang]}.txt"
        example = "daybook" if item["daybook"] else "gallery"
        result += (f"\n[{desktop}]({REPO}/blob/main/examples/{example}/main.blood) · "
                   f"[{web}]({REPO}/tree/main/web/gallery/app) · [{all_items}]({SITE}{index})\n")
    return result


def chinese_index(by_id, lang):
    """Language-specific entry points for clients that never execute the gallery."""
    hant = lang == 1
    title = "元件索引" if hant else "组件索引"
    intro = (f"Dracula 是使用 Blood {BLOOD} 開發 Windows 和 macOS 桌面應用程式的框架。"
             f"以下 {len(by_id)} 份文件涵蓋函式簽名、參數與程式碼。{RELEASE} 已收錄 {len(by_id) - len(MAIN_ONLY)} 個元件範例。"
             if hant else
             f"Dracula 是使用 Blood {BLOOD} 开发 Windows 和 macOS 桌面应用的框架。"
             f"以下 {len(by_id)} 份文档涵盖函数签名、参数和代码。{RELEASE} 已收录 {len(by_id) - len(MAIN_ONLY)} 个组件示例。")
    groups = {
        "controls": ("控制項", "控件"), "forms": ("表單", "表单"),
        "display": ("內容展示", "内容展示"), "navigation": ("導覽", "导航"),
        "charts": ("圖表與進度", "图表与进度"), "feedback": ("提示與回饋", "提示与反馈"),
        "motion": ("動效", "动效"),
        "conversation": ("對話", "对话"), "planner": ("行程規劃", "日程规划"),
    }
    guide = "安裝與開發" if hant else "安装与开发"
    replies = "對話中的生成式介面" if hant else "对话中的生成式界面"
    services = "原生服務與外掛" if hant else "原生服务与插件"
    embedding = "在原生視窗嵌入 Blood 視圖" if hant else "在原生窗口嵌入 Blood 视图"
    extensions = "已簽署的執行期擴充套件" if hant else "已签名的运行时扩展包"
    updates = "應用程式更新與回復" if hant else "应用更新与回滚"
    installers = "安裝包與程式碼簽章" if hant else "安装包与代码签名"
    review = "畫面比對與動效檢查" if hant else "画面对比与动效检查"
    lines = [f"# Dracula · {title}", "", f"> {intro}", "",
             f"[{guide}]({SITE}guide/{LOCALES[lang].lower()}/llms.txt) · [JSON]({SITE}gallery/catalog.json) · "
             f"[English]({SITE}llms.txt) · [Full guide (EN)]({SITE}llms-full.txt)", "",
             f"[Dracula Skill]({REPO}/blob/main/.agents/skills/dracula/SKILL.md) · "
             f"`dracula docs --lang {LOCALES[lang]}` · `dracula skills install`", "",
             f"[{replies} ({RELEASE})]({SITE}genui.md) · [HTML / OpenUI / ChatKit]({SITE}replies/?lang={LOCALES[lang]})", "",
             f"[{services} (EN)]({SITE}services.md) · [WebView (EN)]({SITE}bridge.md)", "",
             f"[{extensions} (EN)]({SITE}extensions.md)", "",
             f"[{embedding} (EN)]({SITE}embedding.md) · [Linux x64 (EN)]({SITE}linux.md)", "",
             f"[{'主題' if hant else '主题'} (EN)]({SITE}themes.md) · "
             f"[{'對話' if hant else '对话'} (EN)]({SITE}conversation.md) · "
             f"[{groups['planner'][lang-1]} (EN)]({SITE}planner.md)", "",
             f"[AppKit {'玻璃材質' if hant else '玻璃材质'} (EN)]({SITE}native-glass.md) · "
             f"[{'原生工具列與 Blood 浮層' if hant else '原生工具栏与 Blood 浮层'} (EN)]({SITE}native-glass.md#blood-overlays-and-the-appkit-toolbar)", "",
             f"[WinUI 3 {'原生控制項' if hant else '原生控件'} (EN)]({SITE}native-winui.md) · "
             f"[{'浮層點擊與焦點' if hant else '浮层点击与焦点'} (EN)]({SITE}native-winui.md#overlay-input-and-focus) · "
             f"[{'建置' if hant else '构建'} ABI 2 (EN)]({REPO}/blob/main/sdk/winui/BUILD.md)", "",
             f"[{'系統字型' if hant else '系统字体'} (EN)]({SITE}system-fonts.md) · "
             f"[排版 (EN)]({SITE}typography.md)", "",
             f"[{updates} (EN)]({SITE}updates.md)", "",
             f"[{installers} (EN)]({SITE}signing.md)", "",
             f"[{review} (EN)]({SITE}ui-review.md)", "",
             f"[{'桌面服務' if hant else '桌面服务'}]({SITE}guide/{LOCALES[lang].lower()}/desktop-services.md) · "
             f"[Daybook · WinUI 3 · Liquid Glass]({SITE}guide/{LOCALES[lang].lower()}/daybook.md) · "
             f"[MimoTrip · AshlarDisplay]({SITE}guide/{LOCALES[lang].lower()}/showcase.md)", ""]
    for group, slugs in GROUPS.items():
        lines.extend([f"## {groups[group][lang-1]}", ""])
        for slug in slugs:
            item = by_id[slug]
            version = " · `main`" if item["mainOnly"] else ""
            link = item["markdownByLocale"][LOCALES[lang]]
            lines.append(f"- [{item['name'][lang]}]({link}) — `{item['fn']}`{version}")
        lines.append("")
    return "\n".join(lines)


def outputs():
    items = list(catalog())
    by_id = {item["id"]: item for item in items}
    order = [slug for group in GROUPS.values() for slug in group]
    if sorted(order) != sorted(by_id) or len(items) != len(by_id) or MAIN_ONLY - by_id.keys():
        raise ValueError("Every example needs a unique id and exactly one group")
    data = dict(schemaVersion=1, release=RELEASE, bloodVersion=BLOOD, locales=LOCALES,
                groups=GROUPS, items=items)
    yield "gallery/catalog.json", json.dumps(data, ensure_ascii=False, indent=2) + "\n"

    intro = (f"Dracula is an MIT-licensed toolkit for native Blood {BLOOD} desktop apps on Windows x64 "
             "and macOS Apple silicon. The source CLI also supports Linux x64. The Blood CLI creates all 14 templates. "
             "The TypeScript template also needs Node.js 20+ and esbuild.")
    availability = f"{len(items) - len(MAIN_ONLY)} gallery examples ship in {RELEASE}."
    if MAIN_ONLY:
        availability += f" Run `blood run daybook.main` in the repository to try the {len(MAIN_ONLY)} unreleased examples marked `main only`."
    index = [f"""# Dracula

> {intro}

{availability}

## Getting started

- [Documentation index]({SITE}guide/llms.txt) — guides and component pages, also available as [one Markdown file]({SITE}guide/llms-full.txt).
- [Desktop services]({SITE}guide/desktop-services.md) — dracula add activation, system or net for desktop apps.
- [Daybook]({SITE}guide/daybook.md) — mix WinUI 3 or Liquid Glass with Blood UI and test overlays on both platforms.
- [App showcase]({SITE}guide/showcase.md) — MimoTrip and AshlarDisplay.
- [Full text]({SITE}llms-full.txt) — installation, CLI, a complete app and all {len(items)} component examples.
- [Trusted WebView]({SITE}bridge.md) — native calls, events, streaming, generated bindings and live refresh.
- [TypeScript frontend]({SITE}typescript.md) — bundle typed calls, JSX, styles and local packages in the native window.
- [Advanced grid]({SITE}advanced-grid.md) — render custom cells, pin section headings, move rows and save column layouts.
- [Themes and Daybook]({SITE}themes.md) — match native and WebUI tokens, switch between Light, Dark and Darcula, and add a searchable command bar.
- [Typography]({SITE}typography.md) — use five type roles across Blood, WebUI, Liquid Glass and WinUI 3.
- [Native glass]({SITE}native-glass.md) — mix AppKit glass behind Blood panels, buttons and cards. [Use Blood overlays with the native toolbar]({SITE}native-glass.md#blood-overlays-and-the-appkit-toolbar).
- [WinUI 3 islands]({SITE}native-winui.md) — add native navigation, calendars, buttons and agenda rows on Windows 11 x64. [Build the ABI 2 adapter]({REPO}/blob/main/sdk/winui/BUILD.md) and try [overlay input and focus]({SITE}native-winui.md#overlay-input-and-focus) in Daybook.
- [Conversation]({SITE}conversation.md) — messages, activity, task progress, choices and edit approval.
- [Planner]({SITE}planner.md) — date selection, agenda rows, durations and usage rings.
- [SQLite]({SITE}sqlite.md) — create a notes app, bind query parameters, roll back transactions and grant named WebView operations.
- [Service plugins]({SITE}services.md) — file monitoring, tray integration and WebView permissions.
- [Linux x64]({SITE}linux.md) — build from source, package an app and create a Debian installer.
- [System fonts]({SITE}system-fonts.md) — select locale-aware system UI families for desktop controls and WebUI.
- [Native embedding]({SITE}embedding.md) — host independent Blood views in a Win32, AppKit or GTK 4 window with a shared library and C SDK.
- [Runtime extensions]({SITE}extensions.md) — sign and embed a tool, install live, roll back failed activation and preserve removal.
- [Application updates]({SITE}updates.md) — signed releases, native confirmation, startup checks and rollback. [Blood client]({SITE}update-client.md).
- [Desktop distribution]({SITE}signing.md) — ZIPs, NSIS setup, disk images, signing and notarization.
- [Visual replies]({SITE}genui.md) — `dracula new Replies --template hybrid --run` combines a script-disabled HTML chart with native OpenUI and ChatKit controls.
- [UI review]({SITE}ui-review.md) — windows, tray menus, headless Blood, WebUI, journeys, motion and pixel comparisons.
- [Component catalog]({SITE}gallery/catalog.json) — JSON with signatures, availability, source URLs, snippets and text in English, Traditional Chinese and Simplified Chinese.
- [Dracula Skill]({REPO}/blob/main/.agents/skills/dracula/SKILL.md) — local agent instructions, also available with `dracula docs --skill`.
- [Build the Blood CLI]({SITE}blood-0.0.30.md) — native builds, package tests and migration to Blood {BLOOD}.
- [Native CLI setup]({SITE}#install) — install [{RELEASE}]({REPO}/releases/tag/{RELEASE}) with Blood {BLOOD}.
- [Git dependency]({REPO}/blob/main/docs/package.md) — package setup and UI permissions for {RELEASE}.
- [Adopt local sources]({REPO}/blob/main/docs/adoption.en.md) — add Dracula to an existing workspace.
- [CLI commands]({REPO}/blob/main/CLI-HELP.txt) — development, cache, build and packaging.
- [繁體中文]({SITE}llms.zh-Hant.txt) · [简体中文]({SITE}llms.zh-Hans.txt) — localized Markdown references.
- [Source]({REPO}) · [License]({REPO}/blob/main/LICENSE)
"""]
    # Pull the platform setup, complete example and CLI text from their maintained sources.
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    start = readme.index("## Install the CLI")
    setup = readme[start:readme.index("<details>", start)].strip()
    setup = re.sub(r"\]\((?!https?://)([^)]+)\)", rf"]({REPO}/blob/main/\1)", setup)
    counter = readme[readme.index("## A window in Blood"):readme.index("## Choose a starting point")].strip()
    cli = (ROOT / "CLI-HELP.txt").read_text(encoding="utf-8").strip()
    native = (GALLERY / "main.blood").read_text(encoding="utf-8")
    model_end = native.index("\n}", native.index("enum Msg {")) + 2
    model = native[native.index("struct Model {"):model_end]
    daybook = (ROOT / "examples/daybook/main.blood").read_text(encoding="utf-8")
    daybook_end = daybook.index("\n}", daybook.index("enum Msg {")) + 2
    daybook_model = daybook[daybook.index("@derive(Copy, Eq)\nenum Page"):daybook_end]
    full = [f"""# Dracula

{intro}

{availability}

{setup}

For an existing workspace, follow the [source adoption guide]({REPO}/blob/main/docs/adoption.en.md).
Choose either a vendored package or a Git dependency for the same package name.

{counter}

## CLI commands

```text
{cli}
```

## TypeScript frontend

Use Node.js 20+ and `dracula new Desk --template typescript --run`. Run `dracula frontend setup` to prepare a machine for offline builds. In [dracula.web.json version 2]({SITE}typescript.md), set `html` and `entry` under `web/`. Import the generated client from `./dracula`, export `mount(root, signal)` and return an optional cleanup function. Keep AI-generated HTML in the script-disabled preview. The CLI bundles imported files on save. Run `tsc --noEmit -p web/tsconfig.json` separately for type checking.

## SQLite

Try `dracula new Notes --template sqlite --run`. For a managed project, `dracula add sqlite` adds the native package without requiring WebUI. Use [bound parameters and transactions]({SITE}sqlite.md) in Blood. Expose only named operations to the trusted page. Generated previews have no database access.

## Advanced grid

Use `dracula.advanced_grid_with` for [custom cells and grouped rows]({SITE}advanced-grid.md). Call `set_row_heights` and `set_sections` with one entry per source row. Enable `movable_rows` to reorder unsorted records. Use `dracula.update_grid_with` for continuous edge scrolling. Assign stable column IDs so `column_settings()` and `restore_columns()` can preserve the layout across language changes.

## Desktop distribution

Use `dracula package --installer` for a Windows per-user setup or a macOS disk image alongside the ZIP. See [signing and notarization]({SITE}signing.md) for prerequisites. Production signing is opt-in. The macOS `--notarize` flag sends the software to Apple.

Use `--template updates` for a [native update window]({SITE}update-client.md) and `package --updates` to create a [signed update feed]({SITE}updates.md). The separate `dracula update` command synchronizes framework source files during development.

## Linux and system fonts

Build the [Linux x64 toolkit]({SITE}linux.md) from source with Blood {BLOOD}, Clang 19+ and wgpu-native 29. Linux packaging produces a relocatable tarball and an optional Debian package. Use [system fonts]({SITE}system-fonts.md) with `dracula.system_fonts()` under `dracula.SystemFontHost` at startup and pass the locale to `dracula.palette` during drawing. Share that locale with `Html.parse(fragment, dark, lang)` for generated previews or `AppPage.trusted(fragment, dark, lang)` for bundled application pages.

## Native embedding

Use `--template embed` and `dracula embed --release` to build the [C SDK]({SITE}embedding.md) for an existing Windows x64, Apple silicon or Linux x64 app. On the UI thread open the trusted local library, attach one child HWND, NSView or GTK widget per model, use dracula_call for requests and dracula_take for events, then detach each view before closing the module. The host owns the event loop. Windows keeps the library mapped until process exit.

## Runtime extensions

Use `--template extensions` to try a [signed word counter]({SITE}extensions.md). `extensions pack` signs a .dext and `extensions embed` generates a Blood constant for offline use. Native code pins publishers and checks host, API, build and requested capabilities before activation. Signed tools run with the trusted page's authority. Never load generated HTML as an extension.

## Native services

Use `dracula new FileMonitor --template services` with the installed CLI. The [monitor]({SITE}services.md) grants a [trusted WebView]({SITE}bridge.md) access to file change notifications. The native app supplies the path and owns the tray. Use the script-disabled preview for AI content.

## UI review

Follow the [UI review guide]({SITE}ui-review.md) for setup and scenario configuration.
Run `dracula ui-review capture --json` in a configured project. Read `screens`, `unmapped`
and the saved run ID. Use `compare --run-id ID --baseline PREVIOUS_ID` for a temporary
comparison or `motion --run-id ID` to inspect recorded traces. Approve baselines only
after visual review. Open the standalone HTML at the path in `report`.

Desktop capture is opt-in and starts real applications. In a trusted checkout, use
`dracula ui-review capture --config desktop` to inspect the Starter window and the
Tray example. A generated app can use `ui-review init --desktop --config desktop`.
For macOS, expect window and menu content only. Use the main branch for menu bar support.

Use `dracula ui-review interact --json` in a trusted Tray project to check window hide,
restore by icon and menu, and normal exit. Read `screens[].steps` for expected and
observed states. Skipped actions provide no evidence of success. View the offline
timeline with `report --run-id ID`. Only capture runs support `compare`.

For [multi-step journeys]({SITE}ui-review.md#run-a-journey), run
`dracula ui-review journey --json` with `.ui-review/journeys.json`. The checkout
includes `--config web-journeys` for WebUI and `--config reply-journeys` for
WASM cards. YAML scenarios require PyYAML. Use synthetic fixtures. Inspect
`screens[].steps[]` for expected and observed values, screenshots and failures.
Each scenario has isolated state and `restart` keeps persisted data. A skipped
step is untested. Rebuild the offline report with `ui-review report --run-id ID`.

For [native outline icons and visual checks]({SITE}ui-review.md#check-for-blank-or-repeated-icons),
use `dracula.icon(mut v, "icon", .Gear, 16.0, p.ink, 2.0)` inside a named control.
Run `dracula ui-review journey --config icons --json` in the checkout with Pillow.
Read `screens[].visualChecks` independently of action results. Equal-size regions
can reveal low contrast and duplicate shapes even when navigation still works.

## Visual replies

Start with `dracula new Replies --template hybrid --run` for a local, offline example. Linux requires [WebKitGTK 6.0]({SITE}linux.md#run-webui-in-a-gtk-window).
Use the [integration guide]({SITE}genui.md), [mixed reply prompt]({SITE}replies/prompt.txt)
and [playground]({SITE}replies/#mixed) for model-generated replies.
Feed decoded UTF-8 message chunks to `dracula.ReplyStream` and wait for `finish()`
before enabling actions. Plain text can surround fenced html, openui and chatkit blocks.
For [OpenAI SSE]({SITE}replies/#sse), pass raw response body bytes to `dracula.OpenAiStream`
or a fetch Response to `readOpenAIResponse(bytes, response, {{signal}})` from `live/blood/stream.js`.
Both Responses and Chat Completions are supported. A successful terminal event ends
transport reading. Require `finish()` or the final `complete: true` snapshot before activation.
Reserve space with `stream.pending_kind()` or JavaScript `reader.pendingKind()`. Render a
fenced body only when it appears in `blocks()`. Keep each card key stable across chunks.
HTML lists and table rows enter automatically. Use `data-dracula-motion="row"` on a
custom row and `data-dracula-motion="bar"` on a chart fill with its final width.
Parse complete supported OpenUI Lang or ChatKit widget blocks with `dracula.GenUi.parse`,
render with `dracula.generated`, and allowlist each action in the application.
For self-contained HTML use the optional `dracula.web` package and [theme tokens]({SITE}live/blood/tokens.css).

## Motion

Use a stable key to animate a numeric value inside a custom control or chart.
The first draw uses the requested value immediately. Later changes start at the
current position and velocity, including rapid reversals.

```blood
let fill = dracula.animated_value(mut v, "fill", target, .Pane)
```

Here `target` is an `f32`. Use `fill` directly when drawing. Applying another
transition to that property would make it lag. Both `.Reduced` and `.Instant`
snap this value to its target. Set `live` to true on `progress` or `progress_ring`
while dragging or supplying an already animated value. These APIs are on `main`.
The gallery follows system motion settings in Auto. Select 0.5× for half-speed
playback or Off to jump directly to the final state.

## Component reference

Each signature comes from the Blood package on `main`. The snippets use the
[desktop gallery]({REPO}/blob/main/examples/gallery/main.blood) or the
[Daybook example]({REPO}/blob/main/examples/daybook/main.blood). In `draw`, `v` is the view,
`p = dracula.palette(app.dark)` supplies the colors and `s` is your model. Adapt the fields
and `Msg` variants below to your app. Handle each message in `update`. The gallery uses
`Item` to select the example in the inspector.

```blood
{model}
```

The Conversation and Planner groups use the Daybook model below. Supply the localized
palette with `a.theme().palette(s.lang)`. Choose `.Light` or `.Dark` for neutral surfaces
and `.Darcula` or `.DarculaLight` for the original palette. Use [theme tokens]({SITE}themes.md)
to match WebUI and Blood colors. See [native glass]({SITE}native-glass.md)
for GlassLayers, glass_panel and glass_button. With the optional [AppKit toolbar]({SITE}native-glass.md#blood-overlays-and-the-appkit-toolbar),
sync the glass layers first, then call `bar.sync_window(mut runner, ui.app.MAIN)` and
`bar.pop(host)`. Keep a full-window stack unpadded so menu and dialog backdrops reach the edges.
The bar stays between the page and overlay views. Only overlay hits intercept clicks.
Fully blocked buttons release focus and ignore direct AppKit actions.
On Windows 11 x64, [WinUI 3 islands]({SITE}native-winui.md) pair `winui_slot` with `WinUIItem`.
Build the Blood app and [ABI 2 adapter]({REPO}/blob/main/sdk/winui/BUILD.md) together. Use Blood
controls if the adapter is missing, incompatible or fails to sync. Keep `WinUI.sync` running
after layout while [overlays]({SITE}native-winui.md#overlay-input-and-focus) are open. The stack
sets the scope of a menu or dialog. Partial overlaps intercept only covered points. Fully
blocked islands give focus back to Blood. Passive tooltips pass input through. Route `pop()`
events to the model and restore the Blood trigger's focus when closing an overlay.
Choose Title, Heading, Body, Label or Caption for text. See [typography]({SITE}typography.md)
for TextTone, the matching WebUI variables and the WinUI 3 resource dictionary.

```blood
{daybook_model}
```

See the [JSON catalog]({SITE}gallery/catalog.json) for localized names, hints and parameter descriptions.
"""]
    for group, slugs in GROUPS.items():
        index.append(f"## {group.title()}\n")
        for slug in slugs:
            item = by_id[slug]
            status = " · `main only`" if item["mainOnly"] else ""
            index.append(f"- [{item['name'][0]}]({item['markdown']}) — `{item['fn']}`{status}")
            for lang in range(len(LOCALES)):
                yield reference_path(slug, lang), reference(item, lang)
            full.append(reference(item, standalone=False))
        index.append("")
    for lang in range(1, len(LOCALES)):
        yield f"llms.{LOCALES[lang]}.txt", chinese_index(by_id, lang)
    yield "llms.txt", "\n".join(index)
    yield "llms-full.txt", "\n".join(full)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Fail if any published reference file is out of date")
    args = parser.parse_args()
    stale = []
    unlisted = set((DOCS / "reference").rglob("*.md"))
    for path, content in outputs():
        target = DOCS / path
        unlisted.discard(target)
        output = content.encode("utf-8")
        if args.check:
            if not target.is_file() or target.read_bytes() != output:
                stale.append(path)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(output)
    if unlisted:
        parser.error("Review obsolete reference pages: " + ", ".join(sorted(str(p.relative_to(DOCS)) for p in unlisted)))
    if stale:
        parser.error("Run python web/gallery/catalog.py to refresh " + ", ".join(stale))


if __name__ == "__main__":
    main()
