# Ресайз панели относительно её положения: клавиша направления двигает
# ГРАНИЦУ между панелями в эту сторону, где бы ни стояла активная панель.
#   kitten relative_resize.py left|right|up|down [шаг]
from typing import Any

from kittens.tui.handler import result_handler


def main(args: list[str]) -> None:
    pass


@result_handler(no_ui=True)
def handle_result(args: list[str], answer: Any, target_window_id: int, boss: Any) -> None:
    direction = args[1] if len(args) > 1 else 'left'
    step = int(args[2]) if len(args) > 2 else 3
    w = boss.window_id_map.get(target_window_id)
    tab = w.tabref() if w else None
    if tab is None:
        return
    has_right = tab.neighboring_group_id('right') is not None
    has_bottom = tab.neighboring_group_id('bottom') is not None
    quality = {
        # есть сосед справа -> граница справа от нас: влево = сужаемся, вправо = растём
        'left': 'narrower' if has_right else 'wider',
        'right': 'wider' if has_right else 'narrower',
        # есть сосед снизу -> граница под нами: вверх = ниже ростом, вниз = выше
        'up': 'shorter' if has_bottom else 'taller',
        'down': 'taller' if has_bottom else 'shorter',
    }.get(direction)
    if quality:
        tab.resize_window(quality, step)
