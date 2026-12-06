# Диспетчер окна «имя вкладки».
#   kitten tab_prompt.py new     — спросить имя и открыть новую вкладку в текущей папке
#   kitten tab_prompt.py rename  — переименовать текущую вкладку
# Работает внутри процесса kitty: собирает цвета темы, текущее имя вкладки и
# содержимое экрана (для затемнённого фона) и запускает tab_prompt_ui.py.
import json
from typing import Any

from kittens.tui.handler import result_handler


def main(args: list[str]) -> None:
    pass


def _hex(c: Any) -> str:
    return f'#{c.red:02x}{c.green:02x}{c.blue:02x}'


def _screen_rows(w: Any) -> list[str]:
    raw: list[str] = []
    w.screen.as_text(raw.append, False, True)
    text = ''.join(raw)
    # \r — маркер переноса длинной строки, \n — конец строки: обе — граница ряда
    rows = text.replace('\r\n', '\n').replace('\r', '\n').split('\n')
    return rows[: w.screen.lines]


@result_handler(no_ui=True)
def handle_result(args: list[str], answer: Any, target_window_id: int, boss: Any) -> None:
    from kitty.fast_data_types import get_options

    mode = args[1] if len(args) > 1 else 'new'
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    tab = w.tabref()
    if tab is None:
        return
    o = get_options()
    payload = {
        'mode': mode,
        'title': 'new tab' if mode == 'new' else 'rename tab',
        'prefill': (tab.name or '') if mode == 'rename' else '',
        'colors': {
            'bg': _hex(o.background),
            'fg': _hex(o.foreground),
            'accent': _hex(o.active_tab_background),
            'accent_fg': _hex(o.active_tab_foreground),
            'muted_bg': _hex(o.inactive_tab_background),
            'muted_fg': _hex(o.inactive_tab_foreground),
            'dim': _hex(o.color8),
        },
        'rows': _screen_rows(w),
    }
    cwd = w.get_cwd_of_child() or ''
    tab_id = tab.id

    def on_done(data: dict[str, Any], _target: int, boss: Any) -> None:
        name = str(data.get('name', '')).strip()
        if mode == 'new':
            from kitty.launch import launch, parse_launch_args

            cli = ['--type=tab']
            if cwd:
                cli.append(f'--cwd={cwd}')
            if name:
                cli += ['--tab-title', name]
            spec = parse_launch_args(cli)
            launch(boss, spec.opts, spec.args)
        else:
            for t in boss.all_tabs:
                if t.id == tab_id:
                    t.set_title(name or None)  # пустое имя -> автоматический заголовок
                    break

    boss.run_kitten_with_metadata(
        'tab_prompt_ui.py', [mode], input_data=json.dumps(payload), window=w, custom_callback=on_done
    )
