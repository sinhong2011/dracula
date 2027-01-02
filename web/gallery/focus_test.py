"""Chrome regression checks for gallery rendering, playback and input."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import expect, sync_playwright


class Docs(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def check(page, url, touch):
    page.goto(url + "gallery/?lang=en#tabs")
    for slug in ("tabs", "rating", "radio-group", "tag-group", "stepper", "accordion", "search-field",
                 "swatch-picker", "kbd", "stat-card", "empty-state", "skeleton", "progress-tracker",
                 "button-group", "listbox", "time-picker", "avatar-group", "banner", "collapsible",
                 "bar-chart", "area-chart", "donut-chart", "heatmap", "gauge", "breakdown-chart", "data-grid",
                 "loading-button", "spinner"):
        page.evaluate("slug => location.hash = slug", slug)
        surface = page.locator(f'#surface[data-component="{slug}"]')
        control = surface.locator("#access input" if slug == "search-field" else "#access button")
        index = 1 if slug in ("tabs", "rating", "swatch-picker", "tag-group", "stepper", "accordion", "loading-button") else 0
        target = control.nth(index)
        expect(target).to_be_visible()
        target.scroll_into_view_if_needed()
        # Blood hit-tests canvas coordinates. DOM click() would bypass the pointer path.
        box = target.bounding_box()
        x, y = box["x"] + box["width"] / 2, box["y"] + box["height"] / 2
        if touch:
            page.touchscreen.tap(x, y)
        else:
            page.mouse.move(x, y)
            page.mouse.down()
            expect(target).to_be_focused()
            expect(target).to_have_css("outline-style", "none")
            page.mouse.up()
        if slug == "banner":
            # Dismissing the announcement replaces the close control.
            expect(target).to_have_attribute("aria-label", "Show banner")
            expect(target).to_have_css("outline-style", "none")
            continue
        if slug == "loading-button":
            expect(target).to_have_attribute("aria-label", "Downloading Photos.zip")
            expect(page.locator("#example-output")).to_have_text("Downloading Photos.zip")
            expect(surface.locator("#access button:disabled")).to_have_count(3)
            expect(surface.locator('#access button[aria-busy="true"]')).to_have_count(1)
            expect(surface).to_have_css("outline-style", "none")
            expect(control.first).to_have_attribute("aria-label", "Download Notes.pdf")
            expect(control.last).to_have_attribute("aria-label", "Download Budget.csv")
            expect(target).to_be_enabled()
            expect(target).to_be_focused()
            expect(target).to_have_attribute("aria-label", "Download Photos.zip")
            if not touch:
                page.keyboard.press("Enter")
                expect(target).to_be_disabled()
                expect(target).to_have_css("outline-style", "solid")
                page.keyboard.press("Tab")
                expect(target).to_be_enabled()
                expect(target).not_to_be_focused()
            continue
        expect(target).to_be_focused()
        expect(target).to_have_css("outline-style", "none")
        if not touch:
            page.mouse.move(1, 1)
            expect(target).to_have_css("outline-style", "none")
        if slug == "spinner":
            expect(page.locator("#example-output")).to_have_text("Sync paused")
            expect(target).to_have_attribute("aria-label", "Resume")
            page.keyboard.press("Space")
            expect(page.locator("#example-output")).to_have_text("Syncing files")
            expect(target).to_be_focused()
            expect(target).to_have_attribute("aria-label", "Pause")
        elif slug == "data-grid":
            expect(surface).to_have_attribute("role", "grid")
            expect(surface.get_by_role("row")).to_have_count(5)
            expect(surface.locator('#access [tabindex="0"]')).to_have_count(1)
            expect(target).to_have_attribute("aria-sort", "ascending")
            page.keyboard.press("End")
            tasks = surface.get_by_role("columnheader", name="Tasks")
            expect(tasks).to_be_focused()
            page.keyboard.press("Enter")
            expect(tasks).to_have_attribute("aria-sort", "ascending")
            expect(surface.locator("[aria-sort]")).to_have_count(1)
            page.keyboard.press("Space")
            expect(tasks).to_have_attribute("aria-sort", "descending")
            page.keyboard.press("ArrowDown")
            first = surface.get_by_role("gridcell", name="Tasks 24")
            expect(first).to_be_focused()
            expect(first).to_have_attribute("aria-selected", "true")
            expect(first).to_have_css("outline-style", "solid")
            page.keyboard.press("Tab")
            expect(first).not_to_be_focused()
            page.keyboard.press("Shift+Tab")
            expect(first).to_be_focused()
            page.keyboard.press("Home")
            expect(surface.get_by_role("gridcell", name="Name Dan")).to_be_focused()
            expect(first).to_have_attribute("aria-selected", "false")
            page.keyboard.press("ArrowUp")
            expect(target).to_be_focused()
        elif slug in ("tabs", "rating", "radio-group", "swatch-picker", "listbox"):
            page.keyboard.press("ArrowDown" if slug == "listbox" else "ArrowRight")
            following = control.nth(index + 1)
            expect(following).to_be_focused()
            expect(following).to_have_css("outline-style", "solid")
            # Switching back to a pointer must clear keyboard styling again.
            if touch:
                page.touchscreen.tap(x, y)
            else:
                page.mouse.click(x, y)
            expect(target).to_be_focused()
            expect(target).to_have_css("outline-style", "none")
        elif slug == "time-picker":
            expect(page.locator("#example-output")).to_contain_text("10")
            page.keyboard.press("ArrowDown")
            expect(page.locator("#example-output")).to_contain_text("09")
            expect(target).to_have_css("outline-style", "solid")
        elif slug == "search-field":
            page.keyboard.insert_text("Budget")
            expect(target).to_have_value("Budget")


def check_advanced_grid(page, touch):
    page.evaluate("location.hash = 'advanced-grid'")
    surface = page.locator('#surface[data-component="advanced-grid"]')
    grid = surface.get_by_role("grid")
    expect(grid).to_have_accessible_name("Advanced data grid")
    for label in ("File", "Type", "KB"):
        expect(grid.get_by_role("columnheader", name=label, exact=True)).to_be_visible()
    expect(grid.get_by_role("row")).to_have_count(5)
    expect(grid.locator('[tabindex="0"]')).to_have_count(1)
    expect(surface.get_by_role("checkbox")).to_have_count(5)
    expect(surface.get_by_role("button", name="", exact=True)).to_have_count(0)
    status = page.locator("#example-output")
    expect(status).to_have_text("1000 rows 1 / 40")

    def activate(target):
        target.scroll_into_view_if_needed()
        box = target.bounding_box()
        click = page.touchscreen.tap if touch else page.mouse.click
        click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)

    column = grid.get_by_role("columnheader", name="File")
    filename = grid.get_by_role("gridcell", name="File Brief.pdf")
    pinned = [node.bounding_box() for node in (column, filename)]
    horizontal = surface.get_by_role("scrollbar", name="Scroll columns")
    expect(horizontal).to_have_attribute("aria-orientation", "horizontal")
    horizontal.focus()
    page.keyboard.press("End")
    expect(horizontal).to_have_attribute("aria-valuenow", "100")
    expect(grid.get_by_role("columnheader", name="Version")).to_be_visible()
    assert [node.bounding_box() for node in (column, filename)] == pinned
    page.keyboard.press("Home")
    expect(horizontal).to_have_attribute("aria-valuenow", "0")
    activate(filename)
    page.keyboard.press("Shift+ArrowRight")
    page.keyboard.press("Shift+ArrowDown")
    expect(grid.locator('[role=gridcell][aria-selected=true]')).to_have_count(4)
    expect(grid.get_by_role("gridcell", name="Type CSV")).to_be_focused()
    def copied():
        return page.evaluate("""() => {
          const data = new DataTransfer()
          const event = new ClipboardEvent('copy', {clipboardData: data, bubbles: true, cancelable: true})
          document.activeElement.dispatchEvent(event)
          return event.defaultPrevented ? data.getData('text/plain') : null
        }""")

    assert copied() == "Brief.pdf\tPDF\nCosts.csv\tCSV"
    page.keyboard.press("Home")
    page.keyboard.press("ArrowUp")
    expect(filename).to_be_focused()
    page.keyboard.press("Enter")
    editor = surface.get_by_role("textbox", name="File", exact=True)
    expect(editor).to_be_focused()
    page.keyboard.insert_text("Draft.pdf")
    expect(editor).to_have_value("Draft.pdf")
    page.keyboard.press("Escape")
    expect(filename).to_be_focused()
    page.keyboard.press("Control+a")
    selection = copied().splitlines()
    assert len(selection) == 25 and all(len(row.split("\t")) == 5 for row in selection)
    assert selection[0] == "Brief.pdf\tPDF\t12\tMei\t84"
    page.keyboard.press("Home")
    page.keyboard.press("F2")
    expect(editor).to_be_focused()
    page.keyboard.press("Escape")
    horizontal.focus()
    page.keyboard.press("Home")

    search = surface.get_by_role("searchbox", name="Search")
    activate(search)
    page.keyboard.insert_text("No match")
    expect(grid.get_by_role("gridcell")).to_have_count(0)
    expect(status).to_contain_text("No matching rows")
    page.keyboard.press("Escape")
    expect(search).to_be_focused()
    page.keyboard.insert_text("Plan")
    expect(search).to_have_value("Plan")
    expect(status).to_have_text("250 rows 1 / 10")
    activate(surface.get_by_role("button", name="All types"))
    expect(status).to_have_text("84 rows 1 / 4")
    activate(surface.get_by_role("button", name="Clear search"))
    expect(search).to_be_focused()
    expect(status).to_have_text("334 rows 1 / 14")
    activate(surface.get_by_role("checkbox", name="Select page"))
    expect(surface.get_by_role("checkbox", name="Select Brief.pdf")).to_be_checked()
    activate(surface.get_by_role("button", name="Next page"))
    expect(status).to_have_text("25 selected 2 / 14")
    expect(surface.get_by_role("checkbox", name="Select page")).not_to_be_checked()
    activate(surface.get_by_role("button", name="Clear selection"))
    size = grid.get_by_role("columnheader", name="KB")
    activate(size)
    expect(size).to_have_attribute("aria-sort", "ascending")
    page.keyboard.press("ArrowDown")
    first = grid.get_by_role("gridcell", name="KB 12", exact=True)
    expect(first).to_be_focused()
    page.keyboard.press("PageDown")
    expect(first).to_have_count(0)
    expect(grid.locator('[role=gridcell]:focus')).to_have_attribute("aria-selected", "true")
    page.keyboard.press("PageUp")
    expect(first).to_be_focused()
    page.keyboard.press("Space")
    expect(surface.get_by_role("checkbox", name="Select Brief.pdf")).to_be_checked()
    expect(surface.get_by_role("checkbox", name="Select page")).to_have_attribute("aria-checked", "mixed")

    resize = surface.get_by_role("slider", name="Resize File")
    width = column.bounding_box()["width"]
    resize.focus()
    page.keyboard.press("ArrowRight")
    expect(column).to_have_css("width", f"{width + 8:g}px")
    page.keyboard.press("Enter")
    expect(column).to_have_css("width", f"{width:g}px")
    rail = surface.get_by_role("scrollbar", name="Scroll rows")
    expect(rail).to_have_attribute("aria-orientation", "vertical")
    rail.focus()
    page.keyboard.press("End")
    expect(rail).to_have_attribute("aria-valuenow", "100")
    expect(first).to_have_count(0)
    page.keyboard.press("Home")
    expect(rail).to_have_attribute("aria-valuenow", "0")
    expect(first).to_have_count(1)
    expect(grid.locator('[tabindex="0"]')).to_have_count(1)
    if not touch:
        box = resize.bounding_box()
        x, y = box["x"] + box["width"] / 2, box["y"] + box["height"] / 2
        page.mouse.move(x, y)
        page.mouse.down()
        page.mouse.move(x + 24, y, steps=4)
        page.mouse.up()
        expect(column).to_have_css("width", f"{width + 24:g}px")
        other = grid.get_by_role("columnheader", name="Type", exact=True)
        start, end = column.bounding_box(), other.bounding_box()
        page.mouse.move(start["x"] + 12, start["y"] + 12)
        page.mouse.down()
        page.mouse.move(end["x"] + end["width"] * 0.8, end["y"] + 12, steps=8)
        page.mouse.up()
        expect(grid.get_by_role("columnheader").first).to_have_accessible_name("Type")
        expect(size).to_have_attribute("aria-sort", "ascending")
        column.focus()
        page.keyboard.press("Alt+ArrowLeft")
        expect(grid.get_by_role("columnheader").first).to_have_accessible_name("File")
        expect(column).to_be_focused()


def check_grid_sort(page, url):
    for lang, title, ascending, descending in (
        ("en", "Type", "Ascending, priority 2", "Descending, priority 2"),
        ("zh-Hant", "類型", "遞增，第 2 順位", "遞減，第 2 順位"),
        ("zh-Hans", "类型", "升序，第 2 顺位", "降序，第 2 顺位"),
    ):
        page.goto(url + "gallery/?lang=" + lang + "#advanced-grid")
        grid = page.locator('#surface[data-component="advanced-grid"]').get_by_role("grid")
        kind = grid.get_by_role("columnheader", name=title, exact=True)
        size = grid.get_by_role("columnheader", name="KB", exact=True)

        def click(target):
            expect(target).to_be_visible()
            target.scroll_into_view_if_needed()
            box = target.bounding_box()
            page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)

        click(kind)
        expect(kind).to_have_attribute("aria-sort", "ascending")
        page.keyboard.down("Shift")
        try:
            click(size)
        finally:
            page.keyboard.up("Shift")
        expect(size).to_have_accessible_description(ascending)
        expect(kind).to_have_attribute("aria-sort", "ascending")
        expect(grid.locator("[aria-sort]")).to_have_count(1)
        size.focus()
        page.keyboard.press("Control+Space")
        expect(size).to_have_accessible_description(descending)
        expect(grid.locator("[aria-sort]")).to_have_count(1)
        kind.focus()
        page.keyboard.press("Shift+Enter")
        expect(kind).to_have_attribute("aria-sort", "descending")
        expect(size).to_have_accessible_description(descending)
        # Dropping the first key promotes the other without changing direction.
        page.keyboard.press("Meta+Enter")
        expect(size).to_have_attribute("aria-sort", "descending")
        expect(grid.locator("[aria-sort]")).to_have_count(1)
        expect(grid.locator("[aria-description]")).to_have_count(0)
        click(size)
        expect(size).to_have_attribute("aria-sort", "ascending")
        if lang == "en":
            # Shrink File first so both fitting gestures must expand it. The
            # longest filenames are outside the viewport on subsequent pages.
            column = grid.get_by_role("columnheader", name="File", exact=True)
            handle = page.get_by_role("slider", name="Resize File", exact=True)
            original = column.evaluate("el => getComputedStyle(el).width")
            handle.focus()
            page.keyboard.press("Home")
            expect(column).not_to_have_css("width", original)
            small = column.bounding_box()["width"]
            box = handle.bounding_box()
            page.mouse.dblclick(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
            fitted = column.evaluate("el => getComputedStyle(el).width")
            assert column.bounding_box()["width"] > small
            handle.focus()
            page.keyboard.press("Enter")
            expect(column).to_have_css("width", original)
            page.keyboard.press("Shift+Enter")
            expect(column).to_have_css("width", fitted)
            expect(size).to_have_attribute("aria-sort", "ascending")


def check_grid_details(page, url):
    for lang, details, compact, label, move in (
        ("en", "Details", "Compact", "Current files", "Move"),
        ("zh-Hant", "詳細資料", "精簡", "目前檔案", "移動"),
        ("zh-Hans", "详细信息", "精简", "当前文件", "移动"),
    ):
        page.goto(url + "gallery/?lang=" + lang + "#advanced-grid")
        surface = page.locator('#surface[data-component="advanced-grid"]')
        tool = surface.get_by_role("button", name=details, exact=True)
        tool.focus()
        page.keyboard.press("Enter")
        reset = surface.get_by_role("button", name=compact, exact=True)
        expect(reset).to_be_visible()
        expect(surface.get_by_role("button", name="", exact=True)).to_have_count(0)
        heading = surface.get_by_role("heading", name=label, exact=True)
        expect(heading).to_be_visible()
        pinned = heading.bounding_box()
        grip = surface.get_by_role("button", name=move + " Brief.pdf", exact=True)
        second = surface.get_by_role("button", name=move + " Costs.csv", exact=True)
        expect(grip).to_have_attribute("aria-keyshortcuts", "Alt+ArrowUp Alt+ArrowDown")
        expect(grip).to_have_css("height", "43px")
        expect(second).to_have_css("height", "29px")
        first_y = grip.bounding_box()["y"]
        assert first_y < second.bounding_box()["y"]
        grip.focus()
        page.keyboard.press("Alt+ArrowDown")
        expect(grip).to_be_focused()
        assert second.bounding_box()["y"] == first_y and grip.bounding_box()["y"] > first_y
        page.keyboard.press("Alt+ArrowUp")
        expect(grip).to_be_focused()
        assert grip.bounding_box()["y"] == first_y

        # Drag from inside the first handle onto the shorter second row.
        a, b = grip.bounding_box(), second.bounding_box()
        page.mouse.move(a["x"] + 6, a["y"] + 12)
        page.mouse.down()
        try:
            page.mouse.move(b["x"] + 6, b["y"] + 13, steps=5)
        finally:
            page.mouse.up()
        expect(second).to_be_visible()
        assert second.bounding_box()["y"] == first_y and grip.bounding_box()["y"] > first_y
        grip.focus()
        page.keyboard.press("Alt+ArrowUp")
        assert grip.bounding_box()["y"] == first_y

        # A click on the handle selects the whole row without moving it.
        a = grip.bounding_box()
        page.mouse.click(a["x"] + 6, a["y"] + 12)
        expect(surface.locator('[role=gridcell][aria-selected=true][aria-label$=" Brief.pdf"]')).to_have_count(1)
        assert grip.bounding_box()["y"] == first_y

        # With the tail of the row fully under the pinned heading it must
        # leave the tab order. The next handle remains available.
        scroll = surface.locator('[role=scrollbar][aria-orientation=vertical]')
        page.mouse.move(a["x"] + 6, a["y"] + 12)
        page_y = page.evaluate("window.scrollY")
        page.mouse.wheel(0, 52)
        expect(grip).to_have_count(0)
        expect(second).to_be_visible()
        assert page.evaluate("window.scrollY") == page_y
        assert heading.bounding_box() == pinned
        scroll.focus()
        page.keyboard.press("Home")
        expect(grip).to_be_visible()

        # The second group enters under the first one. Then it replaces
        # the pinned label, with the same 24-point band and no extra tab stop.
        scroll.focus()
        for _ in range(3):
            page.keyboard.press("PageDown")
        month = surface.get_by_role("heading", name="2025-12", exact=True)
        expect(month).to_be_visible()
        assert heading.bounding_box() == pinned and month.bounding_box()["y"] > pinned["y"]
        page.keyboard.press("PageDown")
        expect(heading).to_have_count(0)
        assert month.bounding_box() == pinned
        page.keyboard.press("Home")
        expect(heading).to_be_visible()
        reset.focus()
        page.keyboard.press("Enter")
        expect(tool).to_be_visible()
        expect(surface.locator("[aria-keyshortcuts]")).to_have_count(0)
        expect(surface.get_by_role("heading")).to_have_count(0)


def check_grid_wheel(page, url):
    page.goto(url + "gallery/?lang=en#advanced-grid")
    surface = page.locator('#surface[data-component="advanced-grid"]')
    start = surface.get_by_role("gridcell", name="Type PDF", exact=True).first
    start.scroll_into_view_if_needed()
    # Use the same position throughout the burst, even as the row moves.
    # A true defaultPrevented means the page will not scroll as well.
    for motion in ("no-preference", "reduce"):
        page.emulate_media(reduced_motion=motion)
        results = start.evaluate("""cell => {
          const root = document.getElementById('surface'), rect = cell.getBoundingClientRect()
          const rail = axis => Number(root.querySelector('[role=scrollbar][aria-orientation=' + axis + ']')
            .getAttribute('aria-valuenow'))
          function wheel(deltaMode, deltaY, extra = {}) {
            const event = new WheelEvent('wheel', { clientX: rect.left + 10, clientY: rect.top + 12,
              cancelable: true, bubbles: true, deltaMode, deltaY, ...extra })
            root.dispatchEvent(event)
            return [event.defaultPrevented, rail('vertical'), rail('horizontal')]
          }
          return [wheel(0, -12), wheel(0, 12.5), wheel(1, 1), wheel(2, 1),
                  wheel(1, 1, {shiftKey:true}), wheel(1, 1, {ctrlKey:true}),
                  wheel(1, 1, {cancelable:false}), wheel(2, -8, {shiftKey:true}),
                  wheel(2, -8), wheel(2, -8)]
        }""")
        top, pixels, lines, page_down, across, zoom, passive, left, home, edge = results
        assert top == edge == [False, 0, 0], results
        assert all(r[0] for r in (pixels, lines, page_down, across, left, home)), results
        assert 0 < pixels[1] < lines[1] < page_down[1] == across[1] == left[1], results
        assert across[2] > 0 and left[2] == 0 and home[1] == 0, results
        assert zoom == passive == [False, *across[1:]], results
    page.emulate_media(reduced_motion="no-preference")


def check_grid_edges(page, url):
    page.goto(url + "gallery/?lang=en#advanced-grid")
    surface = page.locator('#surface[data-component="advanced-grid"]')
    start = surface.get_by_role("gridcell", name="Type PDF", exact=True).first
    across = surface.get_by_role("scrollbar", name="Scroll columns")
    down = surface.get_by_role("scrollbar", name="Scroll rows")
    start.scroll_into_view_if_needed()
    a, b = start.bounding_box(), down.bounding_box()
    page.mouse.move(a["x"] + 12, a["y"] + 10)
    page.mouse.down()
    try:
        # Exactly one move. Timers must keep both axes moving after the
        # origin scrolls out, even though that row is no longer rendered.
        page.mouse.move(b["x"] - 2, b["y"] + b["height"] - 2)
        expect(across).to_have_attribute("aria-valuenow", "100")
        expect(down).to_have_attribute("aria-valuenow", "100")
    finally:
        page.mouse.up()
    text = page.evaluate("""() => {
        const data = new DataTransfer()
        const event = new ClipboardEvent('copy', {clipboardData:data, bubbles:true, cancelable:true})
        document.activeElement.dispatchEvent(event)
        return data.getData('text/plain')
    }""")
    rows = text.splitlines()
    assert len(rows) == 25 and rows[0] == "PDF\t12\tMei\t84" and rows[-1] == "PDF\t900\tMei\t82", rows
    # Switching to taller rows at the end of a page preserves the leading
    # file. The last file moves below the viewport until the next scroll.
    leading = surface.get_by_role("gridcell", name="File Proof 2025-12.pdf", exact=True)
    expect(leading).to_be_visible()
    tool = surface.get_by_role("button", name="Details", exact=True)
    tool.focus()
    page.keyboard.press("Enter")
    expect(surface.get_by_role("button", name="Compact", exact=True)).to_be_visible()
    expect(leading).to_be_visible()
    expect(surface.get_by_role("button", name="Move Brief.pdf", exact=True)).to_have_count(0)
    down.focus()
    page.keyboard.press("End")
    expect(surface.get_by_role("gridcell", name="File Brief 2025-11.pdf", exact=True)).to_be_visible()


def check_navigation(page, url):
    page.goto(url + "gallery/?lang=zh-Hans#swatch-picker")
    expect(page.locator("#setup")).to_have_attribute("href", "../guide/zh-hans/installation/")
    toggle = page.locator("#nav-toggle")
    current = page.locator("#groups a[aria-current]")
    toggle.click()
    expect(current).to_be_focused()
    expect(current).to_be_in_viewport()
    docs = page.locator('#side a[data-t="docs"]')
    expect(docs).to_be_in_viewport()
    expect(docs).to_have_attribute("href", "../guide/zh-hans/components/swatch-picker/")
    page.keyboard.press("Escape")
    expect(toggle).to_be_focused()
    search = page.locator("#search")
    search.click()
    page.keyboard.press("Escape")
    expect(search).to_be_focused()
    page.keyboard.press("Control+k")
    query = page.locator("#query")
    expect(query).to_be_focused()
    query.fill("switch")
    query.press("Enter")
    expect(page.locator("#heading")).to_be_focused()
    expect(toggle).to_have_attribute("aria-expanded", "false")
    page.set_viewport_size({"width": 1280, "height": 720})
    query.fill("switch")
    page.locator("#next").click()
    expect(current).to_have_attribute("href", "#checkbox")
    expect(current).to_be_in_viewport()
    expect(query).to_have_value("")
    for term in ("dracula.table", "datagrid", "資料網格", "数据表格"):
        query.fill(term)
        expect(page.locator('#groups a[href="#data-grid"]')).to_be_visible()
    query.press("Enter")
    expect(current).to_have_attribute("href", "#data-grid")
    for term in ("GridModel", "dracula.update_grid", "虛擬化表格", "虚拟化表格"):
        query.fill(term)
        expect(page.locator('#groups a[href="#advanced-grid"]')).to_be_visible()


def check_playback(page):
    page.evaluate("location.hash = 'ring'")
    surface = page.locator('#surface[data-component="ring"]')
    plus = surface.locator('#access button[aria-label="+10"]')
    expect(plus).to_be_visible()
    plus.scroll_into_view_if_needed()
    output = page.locator("#example-output")
    expect(output).to_have_text("64%")
    slow = page.locator("[data-speed=slow]")
    off = page.locator("[data-speed=off]")
    slow.click()
    expect(slow).to_have_attribute("aria-pressed", "true")
    box = plus.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    expect(output).to_have_text("74%")
    page.emulate_media(reduced_motion="reduce")
    expect(slow).to_be_disabled()
    expect(plus).to_be_focused()
    expect(output).to_have_text("74%")
    page.emulate_media(reduced_motion="no-preference")
    expect(slow).to_have_attribute("aria-pressed", "true")
    off.click()
    expect(output).to_have_text("74%")
    page.reload()
    expect(off).to_have_attribute("aria-pressed", "true")
    page.locator("[data-speed=auto]").click()


def check_gallery_fonts(page, url):
    # Observe what the real WASM renderer passes to canvas. A document-only
    # assertion misses stale faces when the language changes without a reload.
    page.add_init_script("""
        const draw = CanvasRenderingContext2D.prototype.fillText
        window.drawnFonts = new Map()
        CanvasRenderingContext2D.prototype.fillText = function(text, ...args) {
            if (this.canvas.id === 'labels') window.drawnFonts.set(text, this.font)
            return draw.call(this, text, ...args)
        }
    """)
    page.goto(url + "gallery/?lang=en#advanced-grid")
    field = page.locator('#surface[data-component="advanced-grid"] #access input').first
    expect(field).to_be_visible()
    heading = page.locator("#heading")
    expect(heading).to_be_visible()
    cdp = page.context.new_cdp_session(page)
    cdp.send("DOM.enable")
    cdp.send("CSS.enable")
    for lang, label, face in (
        ("en", "File", "system-ui"),
        ("zh-Hant", "檔案", "Microsoft JhengHei UI"),
        ("zh-Hans", "文件", "Microsoft YaHei UI"),
    ):
        if lang != "en":
            page.evaluate("window.drawnFonts.clear()")
            page.locator("#lang").click()
            page.locator(f'#locales [lang="{lang}"]').click()
        expect(page.locator("html")).to_have_attribute("lang", lang)
        page.wait_for_function("label => window.drawnFonts.has(label)", arg=label)
        canvas = page.evaluate("label => window.drawnFonts.get(label)", label)
        family = field.evaluate("el => getComputedStyle(el).fontFamily")
        assert family.startswith("system-ui,") and face in family and canvas.endswith(family), (lang, canvas, family)
        assert heading.evaluate("el => getComputedStyle(el).fontFamily") == family
        # Record installed families as well as the requested CSS stack.
        # Language packs can differ, so require local glyphs and report the names.
        page.evaluate("document.fonts.ready")
        root = cdp.send("DOM.getDocument")["root"]
        node = cdp.send("DOM.querySelector", {"nodeId": root["nodeId"], "selector": "#heading"})
        fonts = cdp.send("CSS.getPlatformFontsForNode", {"nodeId": node["nodeId"]})["fonts"]
        assert fonts and all(not f["isCustomFont"] and f["glyphCount"] for f in fonts), (lang, fonts)
        print(lang, "heading", [f["familyName"] for f in fonts])
        if lang == "zh-Hans":
            assert "Microsoft JhengHei" not in family


def check_button_alignment(page, url):
    # Compare real glyph pixels on the transparent text layer to the button
    # hit boxes. Checking the layout rectangles alone misses font fallback.
    for lang in ("zh-Hant", "zh-Hans", "en"):
        page.goto(url + "gallery/?lang=" + lang + "#button", wait_until="domcontentloaded")
        expect(page.locator('#surface[data-component="button"] #access button')).to_have_count(3)
        gaps = page.evaluate("""() => {
            const canvas = document.getElementById('labels')
            const ctx = canvas.getContext('2d')
            const origin = canvas.getBoundingClientRect()
            const scale = Math.min(devicePixelRatio, 3)
            return Array.from(document.querySelectorAll('#access button'), button => {
                const box = button.getBoundingClientRect()
                const x = Math.round((box.left - origin.left) * scale)
                const y = Math.round((box.top - origin.top) * scale)
                const w = Math.round(box.width * scale)
                const h = Math.round(box.height * scale)
                const pixels = ctx.getImageData(x, y, w, h).data
                let top = h, bottom = -1
                for (let i = 3; i < pixels.length; i += 4) {
                    if (pixels[i] < 64) continue
                    const row = Math.floor(i / (4 * w))
                    top = Math.min(top, row)
                    bottom = Math.max(bottom, row)
                }
                return [button.getAttribute('aria-label'), top, h - 1 - bottom, h]
            })
        }""")
        for label, top, bottom, height in gaps:
            # Allow one device pixel either side of center for rasterization.
            assert top + bottom < height and abs(top - bottom) <= 2, (lang, label, top, bottom)


def main():
    docs = Path(__file__).resolve().parents[2] / "docs"
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(Docs, directory=docs)) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                browser = pw.chromium.launch(channel="chrome")
                url = f"http://127.0.0.1:{server.server_port}/"
                page = browser.new_page(viewport={"width": 360, "height": 680})
                check_navigation(page, url)
                page.close()
                print("gallery navigation passed")
                page = browser.new_page(viewport={"width": 1360, "height": 900})
                check_grid_wheel(page, url)
                check_grid_sort(page, url)
                check_grid_edges(page, url)
                page.close()
                page = browser.new_page(viewport={"width": 1360, "height": 900})
                check_grid_details(page, url)
                page.close()
                print("localized grid sorting, grouping and row movement passed")
                page = browser.new_page(viewport={"width": 1360, "height": 900})
                check_gallery_fonts(page, url)
                page.close()
                print("localized canvas and HTML fonts passed")
                for scale in (1, 1.25, 1.5, 1.8, 2, 3):
                    page = browser.new_page(device_scale_factor=scale, color_scheme="dark",
                                            viewport={"width": 1350, "height": 900})
                    check_button_alignment(page, url)
                    page.close()
                    print("button alignment", scale, "passed")
                for theme in ("light", "dark"):
                    for touch in (False, True):
                        page = browser.new_page(color_scheme=theme, has_touch=touch,
                                                viewport={"width": 390 if touch else 1360, "height": 900})
                        check(page, url, touch)
                        check_advanced_grid(page, touch)
                        check_playback(page)
                        page.close()
                        print(theme, "touch" if touch else "mouse", "passed")
                browser.close()
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()
