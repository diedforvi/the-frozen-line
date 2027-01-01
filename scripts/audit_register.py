"""Обновление автономного реестра из AUDIT.md и протоколов испытаний."""
import argparse
import html
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/audit.html"
DATA = ROOT / "docs/measurements/audit"
PRIORITY = {"P1": {"T-01", "T-02", "STORY-01", "T-03"}, "P3": {"ST-03", "VA-03"}, "Идея": {"GP-05"}}
STATES = {
    "checked": "Проверено в игре",
    "people": "Правка ждёт оценки",
    "observe": "Нужны наблюдения",
    "windows": "Нужен ПК",
    "measure": "Нужен разбор",
    "later": "Отложено",
}
# Содержание, ограничения и выводы берём из реестра. Заголовки здесь не содержат ответов.
SUBJECTS = {
    "T-01": ("checked", "Отказ записи и выход из игры"),
    "T-02": ("checked", "Выбор между основным файлом и резервом"),
    "STORY-01": ("checked", "Пауза при закрытии первого просмотра"),
    "T-03": ("windows", "Приёмка на компьютере с Windows"),
    "EC-03": ("checked", "Ожидание робота у полного склада"),
    "GP-02": ("people", "Текущая работа и личная покупка"),
    "ST-01": ("checked", "Возврат к командам у № 066"),
    "ST-02": ("checked", "Наблюдения и попытка в журнале у № 149"),
    "ST-04": ("people", "Увеличение надписей на приборах"),
    "STORY-02": ("checked", "Сохранение первого варианта встречи"),
    "STORY-03": ("people", "Пауза и жест между репликами"),
    "T-04": ("measure", "Плавность после многих возвратов в меню"),
    "VA-01": ("checked", "Клавиатура на титуле и в настройках"),
    "VA-02": ("people", "Крупные команды, клавиши и суммы"),
    "EC-01": ("observe", "Польза поздних покупок"),
    "GP-01": ("observe", "Время в пути при доставке"),
    "GP-03": ("observe", "Возвращение к пропущенной станции"),
    "GP-04": ("observe", "Поздняя расчистка с остановками и визитами"),
    "ST-05": ("observe", "Первый самостоятельный визит во двор"),
    "STORY-04": ("observe", "Желание продолжить маршрут"),
    "ST-03": ("checked", "Метка незаконченной работы"),
    "VA-03": ("observe", "Звук камеры в контексте сцены"),
    "GP-05": ("later", "Личные цели при повторной игре"),
}
PICTURES = {
    "T-01": ("save-failure.png", "При отказе записи первым выбрано «Остаться»."),
    "VA-01": ("keyboard.png", "Рамка клавиатурного фокуса в настройках."),
    "VA-02": ("large_restored.png", "Продажа после загрузки с переназначенной клавишей."),
}
EXTRAS = {
    "T-02": ("measurements/audit/supplement.json", "Перенос сохранений"),
    "ST-04": ("measurements/audit/zoom.png", "Посмотреть увеличенный прибор"),
    "VA-01": ("measurements/audit/title-focus.png", "Клавиатурный фокус на титуле"),
    "VA-02": ("measurements/audit/large_wide.png", "Кадр с длинной суммой"),
    "GP-04": ("stations.html#visits", "Сравнить время поездки"),
    "T-03": ("measurements/audit/builds.json", "Хеши обоих архивов"),
    "ST-05": ("audit-playtest/README.md", "Порядок закрытого теста"),
}


def link(path, label):
    if path.startswith("docs/"):
        path = path[5:]
    elif not path.startswith(("measurements/", "audit-playtest/", "stations.html")):
        path = "../" + path
    target = (OUT.parent / path.split("#")[0]).resolve()
    if not target.is_file() or ROOT not in target.parents:
        raise ValueError(f"Недоступен материал {path}")
    return f'<a href="{html.escape(path, quote=True)}">{label}</a>'


def inline(line):
    s = html.escape(line)
    s = re.sub(r"\[([^]]+)\]\(([^)]+)\)", lambda m: link(m[2], m[1]), s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", s)


def entry(code, parts):
    priority = next((name for name, ids in PRIORITY.items() if code in ids), "P2")
    state, title = SUBJECTS[code]
    labels = ["В исходной сборке", "Что изменилось", "Граница проверки"]
    if code == "T-03":
        labels = ["Исходное замечание", "Подготовлено", "До выпуска"]
    if len(parts) == 2:
        labels = ["Что известно", "Дальнейшая проверка" if state != "later" else "Решение"]
    explanation = "".join(f"<dt>{k}</dt><dd>{inline(text)}</dd>" for k, text in zip(labels, parts, strict=True))
    picture = ""
    if code in PICTURES:
        image, caption = PICTURES[code]
        if not (DATA / image).is_file():
            raise ValueError(image)
        picture = (f'<figure><a href="measurements/audit/{image}"><img width="960" height="540" '
                   f'loading="lazy" src="measurements/audit/{image}" alt="{caption}"></a>'
                   f'<figcaption>{caption}</figcaption></figure>')
    proof = link(*EXTRAS[code]) if code in EXTRAS else ""
    if state == "people":
        proof += link("audit-playtest/README.md", "Оценка с игроками")
    return f'''<details class="entry {state}" id="{code}" data-priority="{priority}" data-state="{state}">
<summary><span class="rank">{priority}</span><code>{code}</code><span class="subject">{title}</span>
<span class="status">{STATES[state]}</span><span class="cross" aria-hidden="true"></span></summary>
<div class="body"><dl>{explanation}</dl>{picture}
<div class="references">{proof}<a href="#{code}">Ссылка на {code}</a></div></div></details>'''


def section():
    doc = (ROOT / "AUDIT.md").read_text(encoding="utf-8")
    fields = {}
    for line in doc.splitlines():
        if re.match(r"^\| [A-Z]+-\d+ \|", line):
            code, *columns = [c.strip() for c in line.strip("|").split("|")]
            if code in fields:
                raise ValueError(f"Дублируется {code}")
            fields[code] = columns
    if set(fields) != set(SUBJECTS):
        raise ValueError(f"Состав замечаний изменился {set(fields) ^ set(SUBJECTS)}")
    rows = "\n".join(entry(code, fields[code]) for code in SUBJECTS)
    builds, checks, route = [json.loads((DATA / (name + ".json")).read_text(encoding="utf-8"))
                             for name in ("builds", "checks", "route")]
    if not builds["name"] == checks["build"] == route["сборка"]:
        raise ValueError("Разные версии в сводках испытаний.")
    total = 0
    for side in ("mac", "windows"):
        group = checks[side]
        if group["exit_errors"] or group["warnings"]:
            raise ValueError("Есть ошибки или предупреждения. Обновите сводку перед выводом.")
        cases = len(group["cut_write"]) + sum(len(batch) for batch in group["runs"].values())
        if group["processes"] != cases:
            raise ValueError(f"Количество запусков отличается от протокола {side}")
        total += cases
    archives = "".join(f'<dt>{"Mac" if "macOS" in k else "Windows x64"}</dt><dd><code>{v["sha256"]}</code></dd>'
                       for k, v in builds["archives"].items())
    return {
        "name": html.escape(builds["name"]),
        "entries": "\n" + rows + "\n",
        "total": str(total),
        "wagons": str(route["вагоны"]),
        "checksums": archives,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Проверить страницу без изменения файлов")
    args = parser.parse_args()
    original = OUT.read_text(encoding="utf-8")
    result = original
    for key, title in STATES.items():
        if f'<option value="{key}">{title}</option>' not in original:
            raise ValueError(f"Проверьте фильтр результатов {key}")
    for name, value in section().items():
        opening = f"<!-- {name} -->"
        closing = f"<!-- /{name} -->"
        if result.count(opening) != 1 or result.count(closing) != 1:
            raise ValueError(f"Проверьте границы раздела {name}")
        result = result.split(opening)[0] + opening + value + closing + result.split(closing)[1]
    if result != original:
        if args.check:
            raise SystemExit("Страница изменилась. Выполните python3 scripts/audit_register.py")
        OUT.write_text(result, encoding="utf-8")
    print(f"Реестр совпадает с исходными данными, пунктов {len(SUBJECTS)}.")


if __name__ == "__main__":
    main()
