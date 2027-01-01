"""Сводка повторных точек каждой сцены из scripts/audit_soak.py."""
import argparse
import json
from pathlib import Path
from statistics import median

MIB = 1024 * 1024


def summarize(trial, cycles=None):
    events = [json.loads(line) for line in (trial / "samples.jsonl").read_text().splitlines()]
    result = json.loads((trial / "result.json").read_text())
    manifest = json.loads((trial / "manifest.json").read_text())
    phases = {}
    resident = {}
    # ps опрашивается независимо от stdout. Назначаем точки по часам движка,
    # даже если у читателя строк накопилась очередь при загрузке компьютера.
    marks = [r for r in events if r.get("source")=="game"]
    offset = min((r["elapsed"] - r["ticks_ms"]/1000 for r in marks), default=0.0)
    begins = {}
    intervals = {}
    for entry in marks:
        if entry["event"] == "begin":
            begins[(entry["cycle"],entry["phase"])] = offset+entry["ticks_ms"]/1000
        elif entry["event"] == "end":
            phases.setdefault(entry["phase"], []).append(entry.copy())
            key = (entry["cycle"],entry["phase"])
            intervals[key] = (begins[key], offset+entry["ticks_ms"]/1000)
    rss_points = [r for r in events if r["source"]=="ps" and r["rss_kib"]>0]
    for i, sample in enumerate(rss_points):
        when = sample["elapsed"]
        delay = sample.get("measurement_seconds")
        if delay is None:
            # В первом измерении записано начало вызова ps. При большой
            # паузе неизвестно, в какой момент была измерена память.
            delay = rss_points[i+1]["elapsed"]-when if i+1<len(rss_points) else 1.0
            when += delay/2
        if delay > 2.0:
            continue
        for key,(begin,end) in intervals.items():
            if begin <= when-delay/2 and when+delay/2 <= end:
                resident.setdefault(key, []).append(sample)
                break
    metrics = ["objects","nodes","resources","orphans","static_mib","video_mib","rss_mib",
               "p50","p95","p99","max","over34","frames"]
    summary = {}
    for name, points in phases.items():
        for row in points:
            samples = resident.get((row["cycle"], name), [])
            # Последний внешний секундный отсчёт перед внутренним концом интервала.
            row["rss_mib"] = samples[-1]["rss_kib"]/1024 if samples else None
            row["static_mib"] = row["static_bytes"]/MIB
            row["video_mib"] = row["video_bytes"]/MIB
            row["other_game_samples"] = sum(bool(x["other_game_pids"]) for x in samples)
        summary[name] = {"cycles": len(points), "compared_after_warmup": len(points[3:]),
                         "total_frames": sum(x["frames"] for x in points),
                         "frames_over34": sum(x["over34"] for x in points),
                         "worst_ms": max(x["max"] for x in points), "windows": {}}
        windows = {"cold": points[:1], "after_three": points[3:7], "last_four": points[-4:]}
        for label, rows in windows.items():
            if rows:
                values = {}
                for key in metrics:
                    column = [x[key] for x in rows if x[key] is not None]
                    values[key] = round(median(column), 4) if column else None
                if "render" in rows[0]:
                    values["render"] = {
                        key:{p:median(x["render"][key][p] for x in rows) for p in ranks}
                        for key, ranks in rows[0]["render"].items()
                    }
                summary[name]["windows"][label] = {"cycles": [x["cycle"] for x in rows], **values}
        warm = points[3:]
        if warm:
            summary[name]["range_after_three"] = {
                k: [min(row[k] for row in warm), max(row[k] for row in warm)]
                for k in ("nodes","objects","resources","orphans","video_bytes")
            }
    transitions = {}
    for action in ("load","home"):
        values = [x["ms"] for x in events if x.get("event")==action]
        if values:
            transitions[action] = {"first_ms": values[0], "median_ms": median(values), "worst_ms": max(values)}
    gains = [x["добыто_кг"] for x in events if x.get("event")=="home"]
    thermal = {}
    power = {}
    host = trial / "host.jsonl"
    if host.exists():
        for line in host.read_text().splitlines():
            sample = json.loads(line)
            state = sample.get("thermal_state") or "нет данных"
            thermal[state] = thermal.get(state, 0) + 1
            if "power" in sample:
                supply = sample["power"]
                power[supply] = power.get(supply, 0) + 1
    if cycles is not None:
        # Выгружаем только измерения в конце каждой фазы. В журналах
        # наблюдателя есть номера процессов, в таблице они не нужны.
        for name, points in phases.items():
            cycles[name] = [
                {key:point[key] for key in ["cycle", *metrics]} for point in points
            ]
    pacing = {}
    if manifest.get("compare_pacing"):
        for name, points in phases.items():
            groups = {}
            for key, sync in (("limit60", False), ("vsync", True)):
                rows = [r for r in points if bool(r["window"]["vsync"]) == sync]
                if len(rows)*2 != manifest["cycles"] or any(
                        r["window"]["max_fps"] != (0 if sync else 60) for r in rows):
                    raise ValueError(f"Недостаточно сопоставимых циклов {name} {key}")
                groups[key] = {
                    "cycles":[r["cycle"] for r in rows],
                    "interval_p95_ms":median(r["p95"] for r in rows),
                    "render_p95":{metric:median(r["render"][metric]["p95"] for r in rows)
                                  for metric in rows[0]["render"]},
                    "frames":sum(r["frames"] for r in rows),
                    "over34":sum(r["over34"] for r in rows),
                }
            pacing[name] = groups
    return {"build": manifest["build"], "pack_sha256": manifest["pack_sha256"], "thermal_samples":thermal,
            **({"pacing":pacing} if pacing else {}),
            **({"power_samples":power} if power else {}),
            "seed_sha256":manifest["seed_sha256"], "result":result, "phases":summary,
            "production_kg_per_cycle":[min(gains), max(gains)] if gains else [],
            "rss_samples_within_phases":sum(len(samples) for samples in resident.values()),
            "transitions":transitions,"rss_samples":len(rss_points),
            "samples_with_other_game_process":sum(bool(x["other_game_pids"]) for x in rss_points),
            "peak_rss_mib":max((x["rss_kib"]/1024 for x in rss_points),default=None)}


def compare(first, second, previous=None):
    paths = [first, second]
    if previous:
        paths.append(previous)
    if len({p.resolve() for p in paths}) < len(paths):
        raise ValueError("Выберите разные прогоны.")
    pair = []
    setup = None
    for path in paths:
        readings = {}
        report = summarize(path, readings)
        manifest = json.loads((path / "manifest.json").read_text())
        if manifest.get("compare_pacing"):
            raise ValueError("Для графика смены нужны серии с постоянной настройкой вывода.")
        if not report["result"]["ok"] or report["samples_with_other_game_process"]:
            raise ValueError("Для сравнения нужны два успешных прогона без других экземпляров игры.")
        expected = list(range(1, manifest["cycles"]+1))
        if (len(expected) < 11 or set(readings) != {"base", "map", "title"} or
                any([p["cycle"] for p in points] != expected for points in readings.values())):
            raise ValueError("Нужны полные циклы и два непересекающихся окна по четыре цикла после прогрева.")
        host = next(r for r in map(json.loads,(path / "samples.jsonl").read_text().splitlines())
                    if r.get("event") == "setup")
        current = {key:host[key] for key in ("engine","gpu","size","scale","msaa","max_fps")}
        current.update({key:manifest[key] for key in ("seed_sha256","work_seconds","cycles","platform")})
        current["trace_render"] = manifest.get("trace_render",False)
        if setup is not None and current != setup:
            raise ValueError("Снимок, оборудование или условия измерения различаются.")
        setup = current
        pair.append(dict(build=report["build"], pack_sha256=report["pack_sha256"], readings=readings,
                         power=report.get("power_samples", {})))
    return {"setup":setup,"pair":pair[:2], **({"previous": pair[2]} if previous else {})}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trial", type=Path)
    parser.add_argument("--compare", type=Path, help="Данные двух сопоставимых серий для графика смены")
    parser.add_argument("--previous", type=Path, help="Предыдущий кандидат для сравнения с той же исходной сборкой")
    args = parser.parse_args()
    if args.previous and not args.compare:
        parser.error("Укажите общий контрольный прогон через --compare.")
    if args.compare:
        payload = compare(args.trial, args.compare, args.previous)
        print("const shiftData = " + json.dumps(payload, ensure_ascii=False, separators=(",",":")) + ";")
        return
    print(json.dumps(summarize(args.trial), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
