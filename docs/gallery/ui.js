// Same locale order as the catalog and select_example.
export const text = {
  components: ['Components', '元件', '组件'],
  intro: ['Try {count} examples in WebAssembly. Open one to explore its Blood code and API.', '在瀏覽器中試用 {count} 個 WebAssembly 範例，點開元件查看 Blood 程式碼與 API。', '在浏览器中试用 {count} 个 WebAssembly 示例，点开组件查看 Blood 代码与 API。'],
  sourceOnly: ['This component is available on the main branch. Run the gallery from source to try it before the next release.', '此元件已加入 main 分支。下一版發佈前，可從原始碼執行元件庫來試用。', '此组件已加入 main 分支。下一版发布前，可从源码运行组件库来试用。'],
  adopt: ['Use the source package in an existing app', '將原始碼套件加入現有專案', '将源码包加入现有项目'],
  install: ['Install', '安裝', '安装'],
  docs: ['Docs', '文件', '文档'],
  showcase: ['Showcase', '應用案例', '应用案例'],
  templates: ['Templates', '範本', '模板'],
  desktop: ['Desktop gallery', '桌面版展示', '桌面版展示'],
  start: ['Get started', '開始使用', '开始使用'],
  browse: ['Browse components', '瀏覽元件', '浏览组件'],
  language: ['Language', '語言', '语言'],
  light: ['Use light theme', '切換淺色主題', '切换浅色主题'],
  dark: ['Use dark theme', '切換深色主題', '切换深色主题'],
  search: ['Search components', '搜尋元件', '搜索组件'],
  filter: ['Filter navigation', '篩選導覽項目', '筛选导航项'],
  categories: ['Categories', '分類', '分类'],
  all: ['All', '全部', '全部'],
  controls: ['Controls', '控制項', '控件'],
  forms: ['Forms', '表單', '表单'],
  display: ['Display', '內容展示', '内容展示'],
  navigation: ['Navigation', '導覽', '导航'],
  charts: ['Charts & progress', '圖表與進度', '图表与进度'],
  feedback: ['Feedback', '提示與回饋', '提示与反馈'],
  motion: ['Motion', '動效', '动效'],
  empty: ['No matching components.', '找不到符合的元件。', '找不到匹配的组件。'],
  preview: ['Preview', '預覽', '预览'],
  playback: ['Preview motion', '預覽動效', '预览动效'],
  auto: ['Auto', '自動', '自动'],
  off: ['Off', '關閉', '关闭'],
  followSystem: ['Follow system motion settings', '跟隨系統動效設定', '跟随系统动效设置'],
  halfSpeed: ['Play the preview at half speed', '以半速播放預覽', '以半速播放预览'],
  noMotion: ['Turn off transitions', '關閉過渡動畫', '关闭过渡动画'],
  code: ['Code', '程式碼', '代码'],
  fit: ['Fit to width', '適應寬度', '适应宽度'],
  wide: ['Desktop · 640 px', '桌面 · 640 px', '桌面 · 640 px'],
  tablet: ['Tablet · 480 px', '平板 · 480 px', '平板 · 480 px'],
  phone: ['Phone · 320 px', '手機 · 320 px', '手机 · 320 px'],
  previous: ['Previous', '上一個', '上一个'],
  next: ['Next', '下一個', '下一个'],
  copyCode: ['Copy code', '複製程式碼', '复制代码'],
  copyPage: ['Copy for AI', '複製給 AI', '复制给 AI'],
  aiDocs: ['AI tools', 'AI 工具', 'AI 工具'],
  copyCommand: ['Copy commands', '複製指令', '复制命令'],
  copied: ['Copied', '已複製', '已复制'],
  failed: ['Clipboard unavailable', '無法使用剪貼簿', '剪贴板不可用'],
  loading: ['Loading preview…', '載入預覽中…', '正在加载预览…'],
  unavailable: ['Preview unavailable. You can still read and copy the code.', '無法載入預覽，仍可閱讀和複製程式碼。', '无法加载预览，仍可阅读和复制代码。'],
  newApp: ['New app', '新專案', '新项目'],
  existing: ['Existing app', '現有專案', '现有项目'],
  prerequisites: ['Install the Dracula CLI', '安裝 Dracula CLI', '安装 Dracula CLI'],
  permissions: ['Check UI dependencies and FFI permissions first', '先確認 UI 相依套件與 FFI 權限', '先检查 UI 依赖项与 FFI 权限'],
  usage: ['Usage', '用法', '用法'],
  excerpt: ['This snippet uses the desktop gallery’s model, messages and palette. Adapt them to your view and update handler.', '這段程式碼使用桌面版範例的模型、訊息與色盤。請依照你的畫面與更新函式調整。', '这段代码使用桌面版示例的模型、消息与调色板。请根据你的视图和更新函数调整。'],
  native: ['View the full desktop example', '查看完整桌面版範例', '查看完整桌面版示例'],
  web: ['WebAssembly example', 'WebAssembly 範例', 'WebAssembly 示例'],
  param: ['Parameter', '參數', '参数'],
  type: ['Type', '型別', '类型'],
  description: ['Description', '說明', '说明'],
  source: ['View source', '查看原始碼', '查看源代码'],
  here: ['On this page', '本頁內容', '本页内容']
}

const paths = {
  menu: 'M3 6h18M3 12h18M3 18h18',
  github: 'M9 21c-4 1-4-2-6-2m12 4v-4a3 3 0 0 0-1-2.5c4-.5 7-2 7-7a5.5 5.5 0 0 0-1.5-4A5 5 0 0 0 19 1.8c-1.3 0-3 .9-4 1.5a12 12 0 0 0-6 0C8 2.7 6.3 1.8 5 1.8A5 5 0 0 0 4.5 5.5 5.5 5.5 0 0 0 3 9.5c0 5 3 6.5 7 7A3 3 0 0 0 9 19v4',
  search: 'M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0Zm-2 5 6 6',
  globe: 'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0ZM2 12h20M12 2c-6 5-6 15 0 20 6-5 6-15 0-20Z',
  moon: 'M10 2a10 10 0 1 0 12 12A10 10 0 0 1 10 2Z',
  sun: 'M16 12a4 4 0 1 1-8 0 4 4 0 0 1 8 0ZM12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5M17.5 17.5 19 19m-14 0 1.5-1.5m11-11L19 5',
  all: 'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
  controls: 'M3 7h8m5 0h5M3 17h3m5 0h10M16 7a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM11 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0Z',
  forms: 'M7 5H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1h-2M8 3h8v4H8zM8 12h8m-8 4h5',
  display: 'M5 4h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V6q0-2 2-2ZM3 10h18M10 10v10',
  navigation: 'M21 3 3 11l8 2 2 8z',
  charts: 'M3 3v17h18M8 16v-6m5 6V4m5 12V8',
  feedback: 'M3 5q0-2 2-2h14q2 0 2 2v11q0 2-2 2H9l-6 4zM7 8h10M7 13h6',
  motion: 'M3 6h12M1 12h8M5 18h10m2-11 5 5-5 5m-4-5h9',
  left: 'M20 12H4m7-7-7 7 7 7',
  right: 'M4 12h16m-7-7 7 7-7 7',
  caret: 'm9 6 6 6-6 6',
  copy: 'M10 8h9q2 0 2 2v10q0 2-2 2h-9q-2 0-2-2V10q0-2 2-2ZM4 16q-2 0-2-2V4q0-2 2-2h10q2 0 2 2',
  eye: 'M1 12Q12-5 23 12 12 29 1 12ZM15 12a3 3 0 1 1-6 0 3 3 0 1 1 6 0Z',
  code: 'm7 6-6 6 6 6m10-12 6 6-6 6M14 4l-4 16',
  fit: 'M9 4H4v5m11-5h5v5M4 15v5h5m6 0h5v-5',
  monitor: 'M4 4h16q2 0 2 2v10q0 2-2 2H4q-2 0-2-2V6q0-2 2-2ZM12 18v3m-4 0h8',
  tablet: 'M6 3h12q2 0 2 2v14q0 2-2 2H6q-2 0-2-2V5q0-2 2-2ZM11 18h2',
  mobile: 'M8 2h8q2 0 2 2v16q0 2-2 2H8q-2 0-2-2V4q0-2 2-2ZM11 19h2',
  external: 'M5 19 19 5M6 5h13v13'
}

export function icon(name) {
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg')
  svg.setAttribute('width', '16')
  svg.setAttribute('height', '16')
  svg.setAttribute('viewBox', '0 0 24 24')
  svg.setAttribute('aria-hidden', 'true')
  const path = document.createElementNS(svg.namespaceURI, 'path')
  path.setAttribute('d', paths[name])
  svg.append(path)
  return svg
}
