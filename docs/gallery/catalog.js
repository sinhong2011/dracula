export const items = [
  {
    "id": "button",
    "name": [
      "Buttons",
      "按鈕",
      "按钮"
    ],
    "summary": [
      "Try Save, Cancel and Delete to compare button styles.",
      "試按儲存、取消與刪除，比較三種按鈕樣式。",
      "试按保存、取消和删除，比较三种按钮样式。"
    ],
    "hint": [
      "Use .Primary for the main action and .Danger for destructive actions. Handle each message in update.",
      "主要操作用 .Primary，刪除等操作用 .Danger。請在 update 處理各個訊息。",
      "主要操作用 .Primary，删除等操作用 .Danger。请在 update 中处理各条消息。"
    ],
    "code": "dracula.action(mut v, p, \"save\", \"Save\", .Primary, Msg.Press(.Primary))\ndracula.action(mut v, p, \"cancel\", \"Cancel\", .Plain, Msg.Press(.Plain))\ndracula.action(mut v, p, \"delete\", \"Delete\", .Danger, Msg.Press(.Danger))",
    "fn": "dracula.action",
    "source": "pkg/dracula/kit.blood#L113",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "p",
        "type": "Palette",
        "description": [
          "Theme colors from dracula.palette(app.dark).",
          "由 dracula.palette(app.dark) 取得的主題色。",
          "由 dracula.palette(app.dark) 获取的主题色。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "text",
        "type": "str",
        "description": [
          "Label shown on the button.",
          "按鈕上的文字。",
          "按钮上的文字。"
        ]
      },
      {
        "name": "tone",
        "type": "ActionTone",
        "description": [
          "Choose .Primary, .Plain, .Quiet or .Danger.",
          "可選 .Primary、.Plain、.Quiet 或 .Danger。",
          "可选 .Primary、.Plain、.Quiet 或 .Danger。"
        ]
      },
      {
        "name": "msg",
        "type": "Msg",
        "description": [
          "Message sent on activation.",
          "啟用按鈕時送出的訊息。",
          "激活按钮时发送的消息。"
        ]
      }
    ]
  },
  {
    "id": "switch",
    "name": [
      "Switch",
      "開關",
      "开关"
    ],
    "summary": [
      "Turn automatic saving on or off.",
      "開啟或關閉自動儲存。",
      "开启或关闭自动保存。"
    ],
    "hint": [
      "Draw the visible label beside the switch. Pass the same text to label for screen readers.",
      "在開關旁顯示說明文字，並將相同文字傳給 label，供螢幕閱讀器使用。",
      "在开关旁显示说明文字，并将相同文字传给 label，供屏幕阅读器使用。"
    ],
    "code": "dracula.toggle(mut v, \"auto\", \"Save automatically\", s.auto_save, Msg.Toggle,\n    dracula.ToggleSpec { on: p.accent, off: p.line,\n        thumb: if s.auto_save { p.on_accent } else { p.surface } })",
    "fn": "dracula.toggle",
    "source": "pkg/dracula/controls.blood#L37",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "label",
        "type": "str",
        "description": [
          "Accessible name for the switch.",
          "供輔助技術讀取的開關名稱。",
          "供辅助技术读取的开关名称。"
        ]
      },
      {
        "name": "checked",
        "type": "bool",
        "description": [
          "Current on or off state.",
          "目前的開關狀態。",
          "当前的开关状态。"
        ]
      },
      {
        "name": "action",
        "type": "Msg",
        "description": [
          "Message to toggle the value in your model.",
          "用於切換模型中布林值的訊息。",
          "用于切换模型中布尔值的消息。"
        ]
      },
      {
        "name": "spec",
        "type": "ToggleSpec",
        "description": [
          "Track colors, thumb, size, hit height and disabled state.",
          "軌道顏色、滑塊、尺寸、點擊區高度與停用狀態。",
          "轨道颜色、滑块、尺寸、点击区高度和禁用状态。"
        ]
      }
    ]
  },
  {
    "id": "segmented",
    "name": [
      "Segmented control",
      "分段選項",
      "分段控件"
    ],
    "summary": [
      "Switch between day, week and month.",
      "切換日、週、月三種範圍。",
      "切换日、周、月三种范围。"
    ],
    "hint": [
      "Give each label a unique integer. Keep those values stable when translating the labels.",
      "每個選項配一個不重複的整數。切換語言時只更新文字，保留原值。",
      "每个选项配一个不重复的整数。切换语言时只更新文字，保留原值。"
    ],
    "code": "dracula.segmented(mut v, \"range\", [\"Day\", \"Week\", \"Month\"], [0i32, 1i32, 2i32],\n    s.range, dracula.SegmentSpec { cell: 78.0, track: p.canvas, text: p.ink,\n        thumb: p.accent, selected: p.on_accent }) { value => Msg.Range(value) }",
    "fn": "dracula.segmented",
    "source": "pkg/dracula/adjust.blood#L115",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "labels",
        "type": "[str]",
        "description": [
          "Visible options in display order.",
          "依顯示順序排列的選項文字。",
          "按显示顺序排列的选项文字。"
        ]
      },
      {
        "name": "values",
        "type": "[i32]",
        "description": [
          "One integer per label in the same order.",
          "依相同順序為每個選項指定整數。",
          "按相同顺序为每个选项指定整数。"
        ]
      },
      {
        "name": "selected",
        "type": "i32",
        "description": [
          "Value to highlight. An unknown value leaves all options clear.",
          "要標示的值。找不到時不選取任何項目。",
          "要突出显示的值。找不到时不选中任何项。"
        ]
      },
      {
        "name": "spec",
        "type": "SegmentSpec",
        "description": [
          "Cell width, colors and font.",
          "各段寬度、顏色與字型。",
          "各段宽度、颜色和字体。"
        ]
      },
      {
        "name": "pick",
        "type": "|i32| -> Msg",
        "description": [
          "Maps the chosen value to a message.",
          "將選定的值轉換成訊息。",
          "将选中的值转换为消息。"
        ]
      }
    ]
  },
  {
    "id": "slider",
    "name": [
      "Slider",
      "滑桿",
      "滑块"
    ],
    "summary": [
      "Drag the thumb or use the arrow keys to adjust the percentage.",
      "拖曳滑塊或用方向鍵調整百分比。",
      "拖动滑块或用方向键调整百分比。"
    ],
    "hint": [
      "Store both fields from .Drag. Pass live back on the next draw so the thumb follows the pointer without easing.",
      "儲存 .Drag 的兩個欄位。下次繪製時傳回 live，讓滑塊在拖曳時緊跟指標。",
      "保存 .Drag 的两个字段。下次绘制时传回 live，让滑块在拖动时紧跟指针。"
    ],
    "code": "dracula.percent_slider(mut v, \"level\", \"Slider\", s.level, s.live,\n    dracula.PercentSpec { width: 220.0, track: p.line, fill: p.accent }) { change =>\n    Msg.Slide(change)\n}",
    "fn": "dracula.percent_slider",
    "source": "pkg/dracula/adjust.blood#L34",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "label",
        "type": "str",
        "description": [
          "Accessible name for the slider.",
          "供輔助技術讀取的滑桿名稱。",
          "供辅助技术读取的滑块名称。"
        ]
      },
      {
        "name": "value",
        "type": "i32",
        "description": [
          "Integer percentage clamped to 0–100.",
          "整數百分比，限制在 0 到 100 之間。",
          "整数百分比，限制在 0 到 100 之间。"
        ]
      },
      {
        "name": "live",
        "type": "bool",
        "description": [
          "True during a drag. Clear on release or cancel.",
          "拖曳時為 true，放開或取消時設為 false。",
          "拖动时为 true，松开或取消时设为 false。"
        ]
      },
      {
        "name": "spec",
        "type": "PercentSpec",
        "description": [
          "Width, colors, optional ticks and wheel input.",
          "寬度、顏色，以及選用的刻度與滾輪輸入。",
          "宽度、颜色，以及可选的刻度与滚轮输入。"
        ]
      },
      {
        "name": "change",
        "type": "|PercentChange| -> Msg",
        "description": [
          "Converts .Set, .Drag or .Wheel into a message.",
          "將 .Set、.Drag 或 .Wheel 轉換成訊息。",
          "将 .Set、.Drag 或 .Wheel 转换为消息。"
        ]
      }
    ]
  },
  {
    "id": "field",
    "name": [
      "Text field",
      "輸入框",
      "输入框"
    ],
    "summary": [
      "Type a message and press Enter to submit it.",
      "輸入訊息後按 Enter 送出。",
      "输入消息后按 Enter 提交。"
    ],
    "hint": [
      "Apply edits with s.draft.apply_change. If you add a submit button, check that marked_line is empty before sending.",
      "用 s.draft.apply_change 套用編輯。若另設送出按鈕，先確認 marked_line 為空，避免中斷組字。",
      "用 s.draft.apply_change 应用编辑。若另设提交按钮，先确认 marked_line 为空，避免中断输入法组字。"
    ],
    "code": "dracula.field(mut v, p, \"text\", \"Type a message\", s.draft, Msg.Submit) { move change =>\n    Msg.Edit(move change)\n}",
    "fn": "dracula.field",
    "source": "pkg/dracula/kit.blood#L149",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "p",
        "type": "Palette",
        "description": [
          "Theme colors from dracula.palette(app.dark).",
          "由 dracula.palette(app.dark) 取得的主題色。",
          "由 dracula.palette(app.dark) 获取的主题色。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "ID of the input itself. Use it to request focus.",
          "輸入框本身的識別碼，可用來要求焦點。",
          "输入框本身的标识符，可用于请求焦点。"
        ]
      },
      {
        "name": "hint",
        "type": "str",
        "description": [
          "Placeholder shown when the field is empty.",
          "輸入框為空時顯示的提示文字。",
          "输入框为空时显示的提示文字。"
        ]
      },
      {
        "name": "model",
        "type": "ui.TextField",
        "description": [
          "Text, selection and IME composition state.",
          "文字、選取範圍與輸入法組字狀態。",
          "文本、选区和输入法组字状态。"
        ]
      },
      {
        "name": "submit",
        "type": "Msg",
        "description": [
          "Message for Enter after composition finishes.",
          "完成組字後按 Enter 送出的訊息。",
          "完成组字后按 Enter 发送的消息。"
        ]
      },
      {
        "name": "edit",
        "type": "|move ui.FieldChange| -> Msg",
        "description": [
          "Wraps each edit in an app message.",
          "將每次編輯包裝成應用程式訊息。",
          "将每次编辑包装成应用消息。"
        ]
      }
    ]
  },
  {
    "id": "sparkline",
    "name": [
      "Sparkline",
      "趨勢圖",
      "趋势图"
    ],
    "summary": [
      "Switch time ranges to compare peaks across 17 samples.",
      "切換時間範圍，比較 17 筆樣本的高峰。",
      "切换时间范围，比较 17 个样本的峰值。"
    ],
    "hint": [
      "Keep count equal to the sample length. An incomplete series draws a flat baseline.",
      "讓 count 與樣本數一致。資料不完整時只會畫出水平基線。",
      "让 count 与样本数一致。数据不完整时只会画出水平基线。"
    ],
    "code": "dracula.sparkline(mut v, \"trend\", ui.Size { w: 280.0, h: 96.0 },\n    [12u64, 23, 17, 29, 42, 30, 38, 32, 28, 39, 51, 38, 49, 45, 64, 58, 77],\n    p.accent, 17)",
    "fn": "dracula.sparkline",
    "source": "pkg/dracula/charts.blood#L24",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "size",
        "type": "ui.Size",
        "description": [
          "Width and height of the chart in points.",
          "圖表的寬度與高度，單位為點。",
          "图表的宽度和高度，单位为点。"
        ]
      },
      {
        "name": "samples",
        "type": "[u64]",
        "description": [
          "Values in drawing order, scaled to the peak.",
          "依繪製順序排列的數值，以峰值決定比例。",
          "按绘制顺序排列的数值，以峰值决定比例。"
        ]
      },
      {
        "name": "color",
        "type": "ui.Color",
        "description": [
          "Line color and tint for the area below it.",
          "折線與下方漸層使用的顏色。",
          "折线与下方渐变使用的颜色。"
        ]
      },
      {
        "name": "count",
        "type": "u64",
        "description": [
          "Expected sample count. Use 2 to 65 points.",
          "預期樣本數，請使用 2 到 65 個點。",
          "预期样本数，请使用 2 到 65 个点。"
        ]
      }
    ]
  },
  {
    "id": "bars",
    "name": [
      "Mirrored bars",
      "雙向長條圖",
      "双向柱状图"
    ],
    "summary": [
      "Compare incoming and outgoing traffic on one axis.",
      "沿著同一條中軸比較傳入與傳出流量。",
      "沿着同一条中轴比较传入与传出流量。"
    ],
    "hint": [
      "Pair the samples by index. Both series use the same peak, so equal values produce equal bar lengths.",
      "依索引配對上下兩組資料。兩者共用峰值，數值相同的長條會等長。",
      "按索引配对上下两组数据。两者共用峰值，数值相同的柱子会等长。"
    ],
    "code": "dracula.mirrored_bars(mut v, \"traffic\", ui.Size { w: 280.0, h: 96.0 },\n    [24u64, 14, 38, 28, 26, 16, 12, 22, 28, 37, 30, 22, 17, 15, 8, 12, 14, 10,\n        7, 11, 16, 28, 22, 29, 37, 32, 30, 45, 48, 37, 40, 28, 31, 21, 19, 10],\n    [12u64, 16, 25, 18, 31, 15, 19, 25, 21, 30, 14, 11, 9, 17, 28, 19, 15, 12,\n        18, 13, 20, 17, 11, 32, 24, 23, 17, 19, 12, 16, 29, 32, 25, 18, 12, 8],\n    dracula.BarColors { upper: p.accent, lower: p.warning,\n        track: p.canvas, axis: p.surface }, 36)",
    "fn": "dracula.mirrored_bars",
    "source": "pkg/dracula/charts.blood#L60",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "size",
        "type": "ui.Size",
        "description": [
          "Chart width and height in points.",
          "圖表的寬度與高度，單位為點。",
          "图表的宽度和高度，单位为点。"
        ]
      },
      {
        "name": "upper",
        "type": "[u64]",
        "description": [
          "Values that extend above the axis.",
          "從中軸向上延伸的數值。",
          "从中轴向上延伸的数值。"
        ]
      },
      {
        "name": "lower",
        "type": "[u64]",
        "description": [
          "Values that extend below the axis.",
          "從中軸向下延伸的數值。",
          "从中轴向下延伸的数值。"
        ]
      },
      {
        "name": "colors",
        "type": "BarColors",
        "description": [
          "Colors for both series, the tracks and the axis.",
          "兩組長條、底軌與中軸的顏色。",
          "两组柱子、底轨和中轴的颜色。"
        ]
      },
      {
        "name": "count",
        "type": "u64",
        "description": [
          "Expected length of each series.",
          "每組資料的預期長度。",
          "每组数据的预期长度。"
        ]
      },
      {
        "name": "active",
        "type": "bool",
        "description": [
          "Defaults to true. Set false to show only the grid.",
          "預設為 true。設為 false 時只顯示格線。",
          "默认为 true。设为 false 时只显示网格。"
        ]
      }
    ]
  },
  {
    "id": "ring",
    "name": [
      "Progress ring",
      "進度環",
      "进度环"
    ],
    "summary": [
      "Press +10 to extend the arc clockwise or −10 to shorten it.",
      "按 +10 讓圓弧順時針延伸，按 −10 縮短圓弧。",
      "按 +10 让圆弧顺时针延伸，按 −10 缩短圆弧。"
    ],
    "hint": [
      "Use a square canvas for an even margin. The ring fits the shorter side and starts at the top.",
      "使用正方形畫布可讓四邊留白一致。進度環會配合短邊縮放，從頂端開始繪製。",
      "使用正方形画布可让四边留白一致。进度环会适应短边缩放，从顶端开始绘制。"
    ],
    "code": "dracula.progress_ring(mut v, \"ring\", ui.Size { w: 80.0, h: 80.0 },\n    p.line, p.accent, s.level.to_f32(), 100.0, 6.0)",
    "fn": "dracula.progress_ring",
    "source": "pkg/dracula/controls.blood#L4",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "size",
        "type": "ui.Size",
        "description": [
          "Canvas dimensions in points.",
          "畫布尺寸，單位為點。",
          "画布尺寸，单位为点。"
        ]
      },
      {
        "name": "track",
        "type": "ui.Color",
        "description": [
          "Color of the empty track.",
          "未填滿部分的顏色。",
          "未填充部分的颜色。"
        ]
      },
      {
        "name": "ink",
        "type": "ui.Color",
        "description": [
          "Color of the completed portion.",
          "已完成部分的顏色。",
          "已完成部分的颜色。"
        ]
      },
      {
        "name": "value",
        "type": "f32",
        "description": [
          "Completed amount in the same units as total.",
          "完成量，單位與 total 相同。",
          "完成量，单位与 total 相同。"
        ]
      },
      {
        "name": "total",
        "type": "f32",
        "description": [
          "Full amount. Defaults to 1.0. Use 100.0 for percentages.",
          "總量預設為 1.0。使用百分比時傳入 100.0。",
          "总量默认为 1.0。使用百分比时传入 100.0。"
        ]
      },
      {
        "name": "width",
        "type": "f32",
        "description": [
          "Stroke width in points. Defaults to 3.0.",
          "線寬預設為 3.0 點。",
          "线宽默认为 3.0 点。"
        ]
      }
    ]
  },
  {
    "id": "progress",
    "name": [
      "Progress bar",
      "進度條",
      "进度条"
    ],
    "summary": [
      "Adjust the percentage with −10 and +10 to see the bar fill.",
      "用 −10 和 +10 調整百分比，觀察進度條的長度。",
      "用 −10 和 +10 调整百分比，观察进度条的长度。"
    ],
    "hint": [
      "Pass completed and total counts directly. The bar stops at full width and stays empty for a nonpositive total.",
      "直接傳入完成量與總量。進度條最長填至全寬，總量小於或等於零時顯示空白軌道。",
      "直接传入完成量和总量。进度条最长填至全宽，总量小于或等于零时显示空白轨道。"
    ],
    "code": "dracula.progress(mut v, \"bar\", \"filled\", ui.Size { w: 280.0, h: 8.0 },\n    p.line, p.accent, s.level.to_f32(), 100.0)",
    "fn": "dracula.progress",
    "source": "pkg/dracula/charts.blood#L5",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "ID of the full track.",
          "整條軌道的識別碼。",
          "整条轨道的标识符。"
        ]
      },
      {
        "name": "fill_key",
        "type": "str",
        "description": [
          "Child ID for measuring the fill in tests.",
          "填滿區域的子識別碼，可在測試中量測寬度。",
          "填充区域的子标识符，可在测试中测量宽度。"
        ]
      },
      {
        "name": "size",
        "type": "ui.Size",
        "description": [
          "Full width and thickness of the bar in points.",
          "進度條的總寬與厚度，單位為點。",
          "进度条的总宽和厚度，单位为点。"
        ]
      },
      {
        "name": "track",
        "type": "ui.Color",
        "description": [
          "Color of the empty track.",
          "未填滿部分的顏色。",
          "未填充部分的颜色。"
        ]
      },
      {
        "name": "ink",
        "type": "ui.Color",
        "description": [
          "Color of the completed portion.",
          "已完成部分的顏色。",
          "已完成部分的颜色。"
        ]
      },
      {
        "name": "value",
        "type": "f32",
        "description": [
          "Completed amount in the same units as total.",
          "完成量，單位與 total 相同。",
          "完成量，单位与 total 相同。"
        ]
      },
      {
        "name": "total",
        "type": "f32",
        "description": [
          "Full amount. Defaults to 1.0. Use 100.0 for percentages.",
          "總量預設為 1.0。使用百分比時傳入 100.0。",
          "总量默认为 1.0。使用百分比时传入 100.0。"
        ]
      }
    ]
  },
  {
    "id": "notice",
    "name": [
      "Inline notices",
      "行內提示",
      "行内提示"
    ],
    "summary": [
      "Compare information, success and error messages in place.",
      "比較一般、成功與錯誤提示在頁面中的樣式。",
      "比较一般、成功和错误提示在页面中的样式。"
    ],
    "hint": [
      "Give each notice its own key. The symbol and color follow the tone, and screen readers announce the message politely.",
      "每則提示使用不同的識別碼。圖示與顏色會配合提示類型，螢幕閱讀器會等到適當時機再朗讀。",
      "每条提示使用不同的标识符。图标和颜色会配合提示类型，屏幕阅读器会等到适当时机再朗读。"
    ],
    "code": "dracula.notice(mut v, p, \"info\", \"Updates are available\", .Info)\ndracula.notice(mut v, p, \"ok\", \"All files are up to date\", .Success)\ndracula.notice(mut v, p, \"error\", \"Could not connect to the server\", .Error)",
    "fn": "dracula.notice",
    "source": "pkg/dracula/kit.blood#L183",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "p",
        "type": "Palette",
        "description": [
          "Theme colors from dracula.palette(app.dark).",
          "由 dracula.palette(app.dark) 取得的主題色。",
          "由 dracula.palette(app.dark) 获取的主题色。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "text",
        "type": "str",
        "description": [
          "Message that wraps to the available width.",
          "依可用寬度自動換行的訊息。",
          "按可用宽度自动换行的消息。"
        ]
      },
      {
        "name": "tone",
        "type": "NoticeTone",
        "description": [
          "Choose .Info, .Success, .Warning or .Error.",
          "可選 .Info、.Success、.Warning 或 .Error。",
          "可选 .Info、.Success、.Warning 或 .Error。"
        ]
      }
    ]
  },
  {
    "id": "toast",
    "name": [
      "Toast",
      "短暫通知",
      "短时通知"
    ],
    "summary": [
      "Show a save confirmation that clears after 2.4 seconds.",
      "顯示儲存確認通知，2.4 秒後自動清除。",
      "显示保存确认通知，2.4 秒后自动清除。"
    ],
    "hint": [
      "Call app.flash in update. In draw, show app.message with dracula.notice. A new message replaces the previous one.",
      "在 update 呼叫 app.flash，在 draw 用 dracula.notice 顯示 app.message。新通知會取代前一則。",
      "在 update 中调用 app.flash，在 draw 中用 dracula.notice 显示 app.message。新通知会替换上一条。"
    ],
    "code": "app.flash(\"Your changes are saved\")",
    "fn": "dracula.App.flash",
    "source": "pkg/dracula/app.blood#L39",
    "params": [
      {
        "name": "app",
        "type": "App<S>",
        "description": [
          "App instance that owns the message.",
          "儲存這則訊息的應用程式實例。",
          "存储这条消息的应用实例。"
        ]
      },
      {
        "name": "text",
        "type": "str",
        "description": [
          "Message to display. An empty string clears it.",
          "要顯示的訊息。傳入空字串即可清除。",
          "要显示的消息。传入空字符串即可清除。"
        ]
      },
      {
        "name": "error",
        "type": "bool",
        "description": [
          "Set true to mark the message as an error.",
          "設為 true 可將訊息標為錯誤。",
          "设为 true 可将消息标为错误。"
        ]
      },
      {
        "name": "ms",
        "type": "u64",
        "description": [
          "Duration in milliseconds. The default is 2400. Zero keeps it visible.",
          "顯示時間預設為 2400 毫秒。設為零會持續顯示。",
          "显示时间默认为 2400 毫秒。设为零会持续显示。"
        ]
      }
    ]
  },
  {
    "id": "dialog",
    "name": [
      "Dialog",
      "對話框",
      "对话框"
    ],
    "summary": [
      "Open the dialog and confirm or cancel the action.",
      "開啟對話框，選擇確認或取消。",
      "打开对话框，选择确认或取消。"
    ],
    "hint": [
      "Place the panel in a stack. Disable background controls while it is open and return focus to the opener on close.",
      "在堆疊中顯示對話框，開啟時停用背景控制項，關閉後將焦點還給原按鈕。",
      "在堆叠中显示对话框，打开时禁用背景控件，关闭后将焦点还给原按钮。"
    ],
    "code": "let style = v.style(ui.Style { bg: .Some(p.surface), radius: 16.0 })\ndracula.floating_panel(mut v, \"layer\", \"panel\",\n    ui.Box { style, w: .Fixed(380.0), pad: ui.Insets.all(24.0) },\n    dracula.PanelSpec {}, .Dialog) { mut v =>\n    dracula.action(mut v, p, \"cancel\", \"Cancel\", .Plain, Msg.Close(false))\n}",
    "fn": "dracula.floating_panel",
    "source": "pkg/dracula/controls.blood#L88",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "layer",
        "type": "str",
        "description": [
          "Key for the overlay and its backdrop.",
          "浮層與背景遮罩的識別碼。",
          "浮层和背景遮罩的标识符。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Panel ID under the layer’s position node.",
          "浮層中 position 節點下的面板識別碼。",
          "浮层中 position 节点下的面板标识符。"
        ]
      },
      {
        "name": "box",
        "type": "ui.Box",
        "description": [
          "Panel dimensions, spacing and style.",
          "面板的尺寸、間距與樣式。",
          "面板的尺寸、间距和样式。"
        ]
      },
      {
        "name": "spec",
        "type": "PanelSpec",
        "description": [
          "Position, scrolling, scrim and shadow. Centers by default.",
          "位置、捲動、遮罩與陰影。預設置中。",
          "位置、滚动、遮罩和阴影。默认居中。"
        ]
      },
      {
        "name": "backdrop",
        "type": "Backdrop<Msg>",
        "description": [
          "Use .Dialog to block clicks behind the panel.",
          "使用 .Dialog 攔截面板後方的點擊。",
          "使用 .Dialog 拦截面板后方的点击。"
        ]
      },
      {
        "name": "body",
        "type": "|mut ui.View<Msg>| -> ()",
        "description": [
          "Draw the dialog contents and actions here.",
          "在此繪製對話框內容與操作按鈕。",
          "在此绘制对话框内容和操作按钮。"
        ]
      }
    ]
  },
  {
    "id": "navigation",
    "name": [
      "Navigation",
      "導覽",
      "导航"
    ],
    "summary": [
      "Replay the short entrance for a navigation item.",
      "重播導覽項目的短距離進場動畫。",
      "重播导航项的短距离入场动画。"
    ],
    "hint": [
      "Keep the parent mounted. Change the child key when the destination changes to replay the entrance.",
      "保留父層，切換目的地時再變更子項目的識別碼，讓進場動畫重新播放。",
      "保留父级，切换目标页面时再更改子项的标识符，让入场动画重新播放。"
    ],
    "code": "let style = dracula.animated(mut v, .Navigation, ui.Style { bg: .Some(p.accent) })\nv.rect(\"navigation\", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })",
    "fn": "dracula.animated",
    "source": "pkg/dracula/motion.blood#L10",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "effect",
        "type": "Effect",
        "description": [
          ".Navigation starts 3 points below the final position and takes 160 ms.",
          ".Navigation 從目標下方 3 點進場，耗時 160 毫秒。",
          ".Navigation 从目标下方 3 点入场，耗时 160 毫秒。"
        ]
      },
      {
        "name": "base",
        "type": "ui.Style",
        "description": [
          "Style to animate. Defaults to an empty ui.Style.",
          "要套用動效的樣式，預設為空的 ui.Style。",
          "要应用动效的样式，默认为空的 ui.Style。"
        ]
      },
      {
        "name": "immediate_input",
        "type": "bool",
        "description": [
          "Set true to skip the fade and allow input on the first frame.",
          "設為 true 可略過淡入，第一格就能接受輸入。",
          "设为 true 可跳过淡入，第一帧就能接受输入。"
        ]
      }
    ]
  },
  {
    "id": "pane",
    "name": [
      "Pane",
      "面板",
      "面板"
    ],
    "summary": [
      "Replay a content pane sliding up and fading in.",
      "重播內容面板向上滑動並淡入的效果。",
      "重播内容面板向上滑动并淡入的效果。"
    ],
    "hint": [
      "For a pane with an autofocus field, set immediate_input to true. The pane still slides in while the field accepts typing.",
      "面板內有自動聚焦的輸入框時，將 immediate_input 設為 true，滑入期間就能打字。",
      "面板内有自动聚焦的输入框时，将 immediate_input 设为 true，滑入期间就能打字。"
    ],
    "code": "let style = dracula.animated(mut v, .Pane, ui.Style { bg: .Some(p.accent) })\nv.rect(\"pane\", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })",
    "fn": "dracula.animated",
    "source": "pkg/dracula/motion.blood#L10",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "effect",
        "type": "Effect",
        "description": [
          ".Pane starts 6 points below the final position and takes 220 ms.",
          ".Pane 從目標下方 6 點進場，耗時 220 毫秒。",
          ".Pane 从目标下方 6 点入场，耗时 220 毫秒。"
        ]
      },
      {
        "name": "base",
        "type": "ui.Style",
        "description": [
          "Style to animate. Defaults to an empty ui.Style.",
          "要套用動效的樣式，預設為空的 ui.Style。",
          "要应用动效的样式，默认为空的 ui.Style。"
        ]
      },
      {
        "name": "immediate_input",
        "type": "bool",
        "description": [
          "Set true to skip the fade and allow input on the first frame.",
          "設為 true 可略過淡入，第一格就能接受輸入。",
          "设为 true 可跳过淡入，第一帧就能接受输入。"
        ]
      }
    ]
  },
  {
    "id": "popup",
    "name": [
      "Popup",
      "彈出視窗",
      "弹出窗口"
    ],
    "summary": [
      "Replay a popup settling into place from above.",
      "重播彈出視窗從上方滑入的效果。",
      "重播弹出窗口从上方滑入的效果。"
    ],
    "hint": [
      "Mount the popup when it opens. Removing it closes it immediately because this effect has no exit fade.",
      "開啟時掛載彈出視窗。此動效沒有退場淡出，移除視窗就會立即關閉。",
      "打开时挂载弹出窗口。此动效没有退场淡出，移除窗口就会立即关闭。"
    ],
    "code": "let style = dracula.animated(mut v, .Popup, ui.Style { bg: .Some(p.accent) })\nv.rect(\"popup\", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })",
    "fn": "dracula.animated",
    "source": "pkg/dracula/motion.blood#L10",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "effect",
        "type": "Effect",
        "description": [
          ".Popup starts 4 points above the final position and takes 160 ms.",
          ".Popup 從目標上方 4 點進場，耗時 160 毫秒。",
          ".Popup 从目标上方 4 点入场，耗时 160 毫秒。"
        ]
      },
      {
        "name": "base",
        "type": "ui.Style",
        "description": [
          "Style to animate. Defaults to an empty ui.Style.",
          "要套用動效的樣式，預設為空的 ui.Style。",
          "要应用动效的样式，默认为空的 ui.Style。"
        ]
      },
      {
        "name": "immediate_input",
        "type": "bool",
        "description": [
          "Set true to skip the fade and allow input on the first frame.",
          "設為 true 可略過淡入，第一格就能接受輸入。",
          "设为 true 可跳过淡入，第一帧就能接受输入。"
        ]
      }
    ]
  },
  {
    "id": "control",
    "name": [
      "Control",
      "控制項",
      "控件"
    ],
    "summary": [
      "Toggle the color and corner radius of one control.",
      "切換同一控制項的顏色與圓角半徑。",
      "切换同一控件的颜色与圆角半径。"
    ],
    "hint": [
      "Keep the same key as the style changes. Replacing the control loses its previous shape and color.",
      "變更樣式時保留相同的識別碼。若換成新控制項，就無法從原本的形狀與顏色開始過渡。",
      "更改样式时保留相同的标识符。若换成新控件，就无法从原来的形状和颜色开始过渡。"
    ],
    "code": "let ink = if s.rounded { p.success } else { p.accent }\nlet style = dracula.animated(mut v, .Control, ui.Style {\n    bg: .Some(ink), radius: if s.rounded { 26.0 } else { 10.0 }\n})\nv.rect(\"control\", ui.Box { style, w: .Fixed(54.0), h: .Fixed(54.0) })",
    "fn": "dracula.animated",
    "source": "pkg/dracula/motion.blood#L10",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "effect",
        "type": "Effect",
        "description": [
          ".Control interpolates style changes over 160 ms without an entrance offset.",
          ".Control 在 160 毫秒內平順切換樣式，進場時沒有位移。",
          ".Control 在 160 毫秒内平滑切换样式，入场时没有位移。"
        ]
      },
      {
        "name": "base",
        "type": "ui.Style",
        "description": [
          "Set bg and radius to the target color and corner radius.",
          "用 bg 和 radius 指定目標顏色與圓角半徑。",
          "用 bg 和 radius 指定目标颜色和圆角半径。"
        ]
      },
      {
        "name": "immediate_input",
        "type": "bool",
        "description": [
          "This preset already skips the entrance fade.",
          "此預設本身就會略過進場淡入。",
          "此预设本身就会跳过入场淡入。"
        ]
      }
    ]
  },
  {
    "id": "menu",
    "name": [
      "Menu",
      "選單",
      "菜单"
    ],
    "summary": [
      "Choose a language for this preview. The documentation stays in your current language.",
      "試著在選單中切換語言。這只會改變範例中的選項，文件語言會保持不變。",
      "试着在菜单中切换语言。这里只会改变示例中的选项，文档语言保持不变。"
    ],
    "hint": [
      "Store dracula.MenuState in your model. Handle Msg.Menu(change) with dracula.update_menu(mut app.state.menu, mut cmds, change). Use ↑ and ↓ to move, Enter to select and Escape to cancel.",
      "在模型中存放 dracula.MenuState，收到 Msg.Menu(change) 時呼叫 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下鍵移動、Enter 選取、Esc 取消。",
      "在模型中存储 dracula.MenuState，收到 Msg.Menu(change) 时调用 dracula.update_menu(mut app.state.menu, mut cmds, change)。使用上下键移动、Enter 选择、Esc 取消。"
    ],
    "code": "v.stack(\"picker\", ui.Box.fixed(220.0, 166.0)) { mut v =>\n    dracula.menu(mut v, p, \"language\", [\"English\", \"繁體中文\", \"简体中文\"],\n        s.menu, dracula.MenuSpec {}) { change => Msg.Menu(change) }\n}",
    "fn": "dracula.menu",
    "source": "pkg/dracula/menu.blood#L47",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "p",
        "type": "Palette",
        "description": [
          "Theme colors from dracula.palette(app.dark).",
          "由 dracula.palette(app.dark) 取得的主題色。",
          "由 dracula.palette(app.dark) 获取的主题色。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "labels",
        "type": "[str]",
        "description": [
          "Options in display order. Keep the same order when translating them.",
          "依顯示順序排列的選項。翻譯時請保留原本的順序。",
          "按显示顺序排列的选项。翻译时请保留原顺序。"
        ]
      },
      {
        "name": "state",
        "type": "MenuState",
        "description": [
          "Tracks the selected index and whether the menu is open.",
          "記錄選取項目的索引和選單開啟狀態。",
          "记录选中项的索引和菜单打开状态。"
        ]
      },
      {
        "name": "spec",
        "type": "MenuSpec",
        "description": [
          "Position and width in points. By default the trigger is centered horizontally.",
          "位置與寬度，單位為點。觸發按鈕預設水平置中。",
          "位置和宽度，单位为点。触发按钮默认水平居中。"
        ]
      },
      {
        "name": "send",
        "type": "|MenuChange| -> Msg",
        "description": [
          "Wrap each MenuChange in an app message.",
          "將每次 MenuChange 轉成應用程式訊息。",
          "将每次 MenuChange 转为应用消息。"
        ]
      }
    ]
  },
  {
    "id": "tooltip",
    "name": [
      "Tooltip",
      "工具提示",
      "工具提示"
    ],
    "summary": [
      "Hover over Storage, focus it with Tab or tap it to see how much space is in use. Press Escape to dismiss.",
      "將游標移到「儲存空間」、按 Tab 聚焦或輕觸按鈕，即可查看用量。按 Esc 關閉提示。",
      "将鼠标移到“存储空间”、按 Tab 聚焦或轻触按钮，即可查看用量。按 Esc 关闭提示。"
    ],
    "hint": [
      "Start with dracula.TooltipState.Hidden. In update, assign the state from Msg.Tip(state) to app.state.tip. Reserve 40 points above the button for the hint.",
      "初始狀態設為 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 時，將 state 寫入 app.state.tip。按鈕上方需預留 40 點顯示提示。",
      "初始状态设为 dracula.TooltipState.Hidden。在 update 收到 Msg.Tip(state) 时，将 state 写入 app.state.tip。按钮上方需预留 40 点显示提示。"
    ],
    "code": "dracula.tooltip(mut v, p, \"tip\", \"5 GB of 10 GB used\", s.tip,\n    { state => Msg.Tip(state) }) { mut v =>\n    dracula.action(mut v, p, \"storage\", \"Storage\", .Plain, Msg.Tip(.Visible))\n}",
    "fn": "dracula.tooltip",
    "source": "pkg/dracula/tooltip.blood#L46",
    "params": [
      {
        "name": "v",
        "type": "ui.View<Msg>",
        "description": [
          "Current view passed to draw.",
          "傳入 draw 的目前檢視。",
          "传入 draw 的当前视图。"
        ]
      },
      {
        "name": "p",
        "type": "Palette",
        "description": [
          "Theme colors from dracula.palette(app.dark).",
          "由 dracula.palette(app.dark) 取得的主題色。",
          "由 dracula.palette(app.dark) 获取的主题色。"
        ]
      },
      {
        "name": "key",
        "type": "str",
        "description": [
          "Stable ID within the parent.",
          "在父層中保持不變的識別碼。",
          "在父级中保持不变的标识符。"
        ]
      },
      {
        "name": "text",
        "type": "str",
        "description": [
          "Short explanation of the control. An empty string disables the hint.",
          "簡短說明控制項的用途。傳入空字串可停用提示。",
          "简短说明控件的用途。传入空字符串可停用提示。"
        ]
      },
      {
        "name": "state",
        "type": "TooltipState",
        "description": [
          "Hidden, Visible or Dismissed. After Escape, moving within the button keeps the hint closed.",
          "可為 Hidden、Visible 或 Dismissed。按 Esc 後，在按鈕內移動游標不會再次開啟提示。",
          "可为 Hidden、Visible 或 Dismissed。按 Esc 后，在按钮内移动鼠标不会再次打开提示。"
        ]
      },
      {
        "name": "send",
        "type": "|TooltipState| -> Msg",
        "description": [
          "Convert a tooltip state change into an app message.",
          "將提示狀態的變更轉成應用程式訊息。",
          "将提示状态的变化转为应用消息。"
        ]
      },
      {
        "name": "trigger",
        "type": "|mut ui.View<Msg>| -> ()",
        "description": [
          "Draw one focusable button. Keep its action or send .Visible for a help button.",
          "繪製一個可聚焦的按鈕。保留原本操作，或讓說明按鈕送出 .Visible。",
          "绘制一个可聚焦的按钮。保留原本操作，或让帮助按钮发送 .Visible。"
        ]
      }
    ]
  }
];
