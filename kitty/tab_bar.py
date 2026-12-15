# TODO:
from kitty.boss import get_boss
from kitty.fast_data_types import Screen, wcswidth
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb


def set_colors(draw_data: DrawData, screen: Screen, active: bool) -> None:
    fg = draw_data.active_fg if active else draw_data.inactive_fg
    screen.cursor.fg = as_rgb(int(fg))
    screen.cursor.bg = as_rgb(int(draw_data.default_bg))
    screen.cursor.bold = active
    screen.cursor.italic = False


def draw_windows(draw_data: DrawData, screen: Screen, left_end: int) -> None:
    tab = get_boss().active_tab
    if tab is None:
        return

    items = [
        (f"{i}:{w.title}", w is tab.active_window)
        for i, w in enumerate(tab.windows, 1)
    ]
    width = sum(wcswidth(text) for text, _ in items) + len(items) - 1
    start = screen.columns - width
    if start < left_end:  # no room
        return

    set_colors(draw_data, screen, False)
    screen.draw(" " * (start - screen.cursor.x))

    for n, (text, active) in enumerate(items):
        if n:
            set_colors(draw_data, screen, False)
            screen.draw(" ")
        set_colors(draw_data, screen, active)
        screen.draw(text)


def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    before: int, max_title_length: int, index: int,
    is_last: bool, extra_data: ExtraData,
) -> int:
    set_colors(draw_data, screen, tab.is_active)
    screen.draw(f"{index}:{tab.title} ")
    end = screen.cursor.x

    # skip the right side while kitty is only measuring the tabs
    if is_last and not getattr(extra_data, "for_layout", False):
        draw_windows(draw_data, screen, end)

    return end
