# Custom kitty tab bar:
#   left  -> list of tabs           "1:nvim 2:emacs"
#   right -> windows of active tab  "1:nvim 2:grep -rn test"
from kitty.boss import get_boss
from kitty.fast_data_types import Screen, is_tab_bar_visible, wcswidth
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb
from kitty.tabs import TabManager

# id of the active tab seen during the current draw pass
_active_tab_id = -1


def set_colors(
    draw_data: DrawData, screen: Screen, active: bool, tab: TabBarData | None = None
) -> None:
    """Same colors as kitty's own tabs (active/inactive_tab_* options)."""
    if tab is not None:
        fg, bg = draw_data.tab_fg(tab), draw_data.tab_bg(tab)
    elif active:
        fg, bg = int(draw_data.active_fg), int(draw_data.active_bg)
    else:
        fg, bg = int(draw_data.inactive_fg), int(draw_data.inactive_bg)
    screen.cursor.fg = as_rgb(fg)
    screen.cursor.bg = as_rgb(bg)
    screen.cursor.bold = active
    screen.cursor.italic = False


def set_bar_colors(draw_data: DrawData, screen: Screen) -> None:
    """Empty space of the bar."""
    screen.cursor.fg = 0
    screen.cursor.bg = as_rgb(int(draw_data.default_bg))
    screen.cursor.bold = screen.cursor.italic = False


def truncate(text: str, width: int) -> str:
    if width <= 0:
        return ""
    if wcswidth(text) <= width:
        return text
    while text and wcswidth(text) > width - 1:
        text = text[:-1]
    return text + "…"


def draw_windows(draw_data: DrawData, screen: Screen, left_end: int) -> None:
    tab = get_boss().tab_for_id(_active_tab_id)
    if tab is None:
        return

    items = [
        (f" {i}:{w.title} ", w is tab.active_window)
        for i, w in enumerate(tab.windows, 1)
    ]
    # leave a gap after the tabs and one free cell at the end, kitty erases
    # from the cursor to the end of the line after drawing
    available = screen.columns - 1 - (left_end + 2)
    if available <= 0 or not items:
        return

    # shrink every title evenly until the list fits
    if sum(wcswidth(t) for t, _ in items) > available:
        per_item = max(3, available // len(items))
        items = [(" " + truncate(t[1:-1], per_item - 2) + " ", a) for t, a in items]
    width = sum(wcswidth(t) for t, _ in items)
    if width > available:
        return

    set_bar_colors(draw_data, screen)
    screen.draw(" " * (screen.columns - 1 - width - screen.cursor.x))
    for text, active in items:
        set_colors(draw_data, screen, active)
        screen.draw(text)
    set_bar_colors(draw_data, screen)


def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    before: int, max_title_length: int, index: int,
    is_last: bool, extra_data: ExtraData,
) -> int:
    global _active_tab_id
    if tab.is_active:
        _active_tab_id = tab.tab_id

    set_colors(draw_data, screen, tab.is_active, tab)
    screen.draw(" " + truncate(f"{index}:{tab.title}", max_title_length - 2) + " ")
    end = screen.cursor.x
    set_bar_colors(draw_data, screen)

    # skip the right side while kitty is only measuring the tabs
    if is_last and not extra_data.for_layout:
        draw_windows(draw_data, screen, end)

    return end


# {{{ Visibility: show the bar with >= tab_bar_min_tabs tabs (kitty's rule)
# OR when the active tab has >= 2 windows. kitty has no option for the second
# case, so patch TabManager (this module is loaded inside kitty at startup).
_orig_visible = getattr(TabManager, "_orig_tab_bar_should_be_visible", None)
if _orig_visible is None:
    _orig_visible = TabManager.tab_bar_should_be_visible
    TabManager._orig_tab_bar_should_be_visible = _orig_visible
    TabManager._orig_mark_tab_bar_dirty = TabManager.mark_tab_bar_dirty


def _should_be_visible(self: TabManager) -> bool:
    if _orig_visible.fget(self):
        return True
    tab = self.active_tab
    return tab is not None and len(tab.windows) > 1


def _mark_tab_bar_dirty(self: TabManager) -> None:
    TabManager._orig_mark_tab_bar_dirty(self)
    # kitty only re-lays out the bar when tabs change; do it when the window
    # count crosses the threshold too
    if getattr(self, "_relayouting_tab_bar", False) or self.tab_bar_hidden:
        return
    if is_tab_bar_visible(self.os_window_id) != self.tab_bar_should_be_visible:
        self._relayouting_tab_bar = True
        try:
            self.layout_tab_bar()
            self.resize(only_tabs=True)
        finally:
            self._relayouting_tab_bar = False


TabManager.tab_bar_should_be_visible = property(_should_be_visible)
TabManager.mark_tab_bar_dirty = _mark_tab_bar_dirty
# }}}
