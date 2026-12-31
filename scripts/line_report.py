"""Сверка начальных маршрутов. Собирать из локальных прогонов с --refresh."""
from pathlib import Path
import collections
import json
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/measurements/line"
PICS = ROOT / "docs/screenshots/line"
OLD = ROOT / ".cache/qa-1.2.1/mac/session"
NEW = ROOT / ".cache/qa-1.2.2/mac/session"
VIEW = NEW.parent / "gallery"
CASES = {
    "controlMine": OLD, "controlLook": OLD, "plainMine": NEW, "plainLook": NEW,
    "earlyMine": NEW, "earlyLook": NEW, "controlMineView": OLD,
    "controlLookView": OLD, "mineView": VIEW, "openingStairs": VIEW,
}


def copy_evidence():
    PICS.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, parent in CASES.items():
        path, = list((parent/name/"snaps").glob("pass_*/review.json"))
        shutil.copyfile(path, OUT/(name+".json"))
    def shots(here, names):
        for pair in names.split():
            src, _, dst = pair.partition("=")
            shutil.copyfile(here/(src+".png"), PICS/((dst or src)+".png"))
    shots(OLD/"controlMineView/snaps/pass_old_mine_door",
          "filled_before=old_full filled_after=old_drop lit_2=old_link")
    shots(VIEW/"mineView/snaps/pass_new_mine_door",
          "filled_before=full filled_after=drop lit_2=link mixed_after=settled")
    shots(VIEW/"openingStairs/snaps/pass_new_look_side",
          "approach_2=approach lever_2=lever activated_2=hatch edge_2_0=threshold edge_2_2=above "
          "side_3_before=wheel to_kitchen=kitchen uncovered=window lit_4=heat port_2_before=port")
    shots(VIEW/"loading/snaps/loading_800", "st_combined=combined")
    shots(VIEW/"relay_puzzle/snaps/relay_notes_800",
          "st_far_journal=journal_far st_step0=relay st_step1=help1 st_step2=help2 st_step3=help3")
    complete=VIEW/"station/snaps/iney_zero_800"
    if not (complete/"review.json").exists():
        complete=ROOT/".cache/iney_train_800"
    shots(complete, "st_evidence=evidence st_sender=sender st_second=retry st_reply=answer")
    shutil.copyfile(complete/"review.json", OUT/"village.json")


def row(name):
    d=json.loads((OUT/(name+".json")).read_text())
    assert d["errors"]=="" and d["loads"]>=5
    assert (d['version']=="1.2.1") == name.startswith("control")
    end=d["end"]
    assert abs(sum(d["volume"])-end["mined"]) < .00001
    assert abs(end["mined"]-sum(end[key] for key in ["sold","water","stock","bag"]))<.00001
    at={o["event"]:o for o in d["stages"]}
    first=at["first_purchase"]
    assert first["tool"]==1 and abs(first["earned"]-first["money"]-280)<.001
    assert at["lit_2"]["hub"]==0
    if not name.startswith("control"):
        assert "Лоток № 001" in at["lit_2"]["loadinfo"]
        if "filled_before" in at:
            assert at["filled_before"]["prompt"].startswith("R")
            assert "полон" not in str(at["filled_after"]["notes"]).lower()
    full=collections.Counter(o[0] for o in d["road"] if o[0].startswith("walk_"))
    assert sum(full.values())==d["return"]
    return dict(checks=d["checks"],loads=d["loads"],graphical=d["graphical"],
        first={k:first[k] for k in ("elapsed","hits","trips","earned","money","metres")},
        returns=[full["walk_"+str(i)] for i in range(4)],
        far=d["return"]-full["walk_0"],marks=d["markers"],
        end={k:end[k] for k in ("elapsed","metres","hits","trips","mined","sold","money","travel")})


if __name__=="__main__":
    if "--refresh" in sys.argv:copy_evidence()
    rows={name:row(name) for name in CASES}
    for path in ["Mine","Look"]:
        a,b,c=[rows[prefix+path] for prefix in ["control","plain","early"]]
        for field in ("hits","trips","money","earned"):
            assert abs(a["first"][field]-b["first"][field])<.001
            assert abs(b["first"][field]-c["first"][field])<.001
        assert a["returns"]==b["returns"] and a["end"]["hits"]==b["end"]["hits"]
        assert c["far"]<b["far"] and c["end"]["metres"]<b["end"]["metres"]
        print(path,"возвраты",b["far"],c["far"],"метры",round(b["end"]["metres"],1),round(c["end"]["metres"],1))
    print("Маршрутов",len(rows),"проверок",sum(x["checks"] for x in rows.values()))
    if "--refresh" in sys.argv:
        (OUT/"summary.json").write_text(json.dumps(rows,ensure_ascii=False,indent=2)+"\n")
    else:
        assert json.loads((OUT/"summary.json").read_text())==rows
