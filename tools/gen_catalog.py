#!/usr/bin/env python3
"""Generate AzerothAquarium/Data/Catalog.lua: one record per item that can come out of a fishing
loot window in WoW Forever build 1.60.1.71139, with the kind it has in the aquarium.

Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01 (fish live in the tank, junk
becomes decor, coins and treasure become collections and treasure decor, trophy fish go on a trophy
wall). The output is GENERATED: never hand-edit it; change SEEDS below and re-run.

Where each field comes from:
  * the ID list and each item's kind: SEEDS below, one entry per research table row, cited as
    docs/research/<file>:<line>. The ID lists come from:
      - docs/research/forever-fishing.md (the catch catalogue, sections 3.4-4.8)
      - docs/research/forever-api.md (section b3, fish item classes)
      - docs/research/fishing-log-addon.md (section C)
    The generator checks that every cited line mentions the ID, or a range that covers it.
  * name (enUS) and quality: ItemSparse.Display_lang and ItemSparse.OverallQualityID
  * classID, subclassID and icon (a fileID): Item.ClassID, Item.SubclassID and Item.IconFileDataID
  Both tables are wago.tools DB2 CSV exports for the build:
    https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71139
    https://wago.tools/db2/Item/csv?build=1.60.1.71139
  An ID missing from both tables is dropped. An ID with an Item row but no ItemSparse row is kept
  without a name or quality: the research notes that some live items reach the client only by
  hotfix (docs/research/forever-fishing.md:34).

Usage (downloads are untrusted data: keep them outside the repo, each in its own empty directory):
  python3 -I tools/gen_catalog.py --itemsparse FILE --item FILE [--out PATH] [--check] [--date YYYY-MM-DD]
  python3 -I tools/gen_catalog.py --download DIR [--out PATH]   # fetch both CSVs (200 MB cap each) into DIR
--check renders the catalog and exits 1 if it differs from --out (ignoring the generated-on date).
"""
import argparse, csv, datetime, hashlib, re, sys, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = "1.60.1.71139"
URLS = {
    "ItemSparse": f"https://wago.tools/db2/ItemSparse/csv?build={BUILD}",
    "Item": f"https://wago.tools/db2/Item/csv?build={BUILD}",
}
MAX_DOWNLOAD = 200 * 1024 * 1024
KINDS = ("fish", "junk", "coin", "treasure", "trophy", "quest", "reagent", "other")

FF = "docs/research/forever-fishing.md"
FA = "docs/research/forever-api.md"
FL = "docs/research/fishing-log-addon.md"


def span(a, b):
    return list(range(a, b + 1))


# The 44 named Dalaran hero coins sit in 286263-286328 with three unrelated quest items
# (forever-fishing.md:112). A row is a coin when the client tables say Poor, class 15/0, and the
# name ends in "Copper Coin", "Silver Coin" or "Gold Coin".
HERO_COINS = "hero-coins"
HERO_COIN_RANGE = (286263, 286328)

# (file, line, kind, ids). The first row that lists an ID gives its src; later rows must agree on
# the kind. Kinds follow the owner's decision; the calls the decision does not settle are marked
# CURATION and listed in the slice report for the owner.
SEEDS = [
    # Fish: the tank (forever-fishing.md section 4.2).
    (FF, 180, "fish", [6291]),    # Raw Brilliant Smallfish
    (FF, 181, "fish", [6303]),    # Raw Slitherskin Mackerel
    (FF, 182, "fish", [6289]),    # Raw Longjaw Mud Snapper
    (FF, 183, "fish", [6361]),    # Raw Rainbow Fin Albacore
    (FF, 184, "fish", [6317]),    # Raw Loch Frenzy
    (FF, 185, "fish", [6308]),    # Raw Bristle Whisker Catfish
    (FF, 186, "fish", [21071]),   # Raw Sagefish
    (FF, 187, "fish", [251524]),  # Whimsyfin (new in Forever, 7/11)
    (FF, 188, "fish", [6522]),    # Deviate Fish (0/5)
    (FF, 189, "fish", [6362]),    # Raw Rockscale Cod
    (FF, 190, "fish", [8365]),    # Raw Mithril Head Trout
    (FF, 191, "fish", [21153]),   # Raw Greater Sagefish
    (FF, 192, "fish", [4603]),    # Raw Spotted Yellowtail
    (FF, 193, "fish", [13754]),   # Raw Glossy Mightfish
    (FF, 194, "fish", [13758]),   # Raw Redgill
    (FF, 195, "fish", [13759]),   # Raw Nightfin Snapper
    (FF, 196, "fish", [13760]),   # Raw Sunscale Salmon
    (FF, 197, "fish", [13756, 13755]),  # Raw Summer Bass, Raw Winter Squid (0/5)
    (FF, 198, "fish", [13889]),   # Raw Whitescale Salmon
    (FF, 199, "fish", [13888, 13893]),  # Darkclaw Lobster, Large Raw Mightfish (0/5)
    (FF, 200, "fish", [13890]),   # Raw Plated Armorfish (12/0, not a quest item)
    (FF, 201, "fish", [13422]),   # Stonescale Eel (7/11)
    (FF, 202, "fish", [13757]),   # Lightning Eel (7/11)
    (FF, 203, "fish", [6358, 6359]),    # Oily Blackmouth, Firefin Snapper (7/11)
    (FF, 204, "fish", [8959]),    # Raw Spinefin Halibut
    (FF, 225, "fish", [6458]),    # Oil Covered Fish, from Oil Spill pools (0/8)
    # Bloated fish, the Fishing Rack's "uncommon fish" (section 4.4). CURATION: fish, not treasure,
    # although each opens like a container.
    (FF, 235, "fish", [6643]),
    (FF, 236, "fish", [6644]),
    (FF, 237, "fish", [6645]),
    (FF, 238, "fish", [6646]),
    (FF, 239, "fish", [6647]),
    (FF, 240, "fish", [8366]),
    (FF, 241, "fish", [21162, 21163]),
    (FF, 242, "fish", [21164]),
    (FF, 243, "fish", [13881]),
    (FF, 244, "fish", [13891, 21243]),
    # Pool reagents (section 4.2): the "plant/reagent" category (section 8).
    (FF, 205, "reagent", [7070, 7079, 7080]),  # Elemental Water, Globe of Water, Essence of Water
    (FF, 206, "reagent", [3820]),              # Stranglekelp
    # CURATION: other. Rumsey Rum from debris pools is a drink, neither junk nor treasure.
    (FF, 206, "other", [20709, 21114, 21151]),
    # CURATION: treasure. Clams open into pearls and clam meat.
    (FF, 207, "treasure", [5523, 5524, 7973]),
    # Treasure containers (section 4.5): collections and treasure decor.
    (FF, 252, "treasure", [6356]),                       # Battered Chest
    (FF, 253, "treasure", [20708]),                      # Tightly Sealed Trunk
    (FF, 254, "treasure", [6351, 6353]),                 # Dented Crate, Small Chest
    (FF, 255, "treasure", [6354, 6355, 13875, 13918]),   # Small / Sturdy / Ironbound / Reinforced Locked Chest
    (FF, 256, "treasure", [21113]),                      # Watertight Trunk
    (FF, 257, "treasure", [6352, 6357, 13874]),          # Waterlogged / Sealed / Heavy Crate
    (FF, 258, "treasure", [21150]),                      # Iron Bound Trunk
    (FF, 259, "treasure", [21228]),                      # Mithril Bound Trunk
    (FF, 260, "treasure", [6307]),                       # Message in a Bottle (not Jang's 274974)
    # Trophy "N Pound" fish (section 4.6): the trophy wall.
    (FF, 270, "trophy", [6292, 6294, 6295]),                       # Mud Snapper
    (FF, 271, "trophy", [6309, 6310, 6311, 6363, 6364]),           # Catfish
    (FF, 272, "trophy", span(13901, 13906)),                       # Salmon
    (FF, 273, "trophy", [13885, 13886, 13882, 13883, 13884, 13887]),  # Redgill
    (FF, 274, "trophy", span(13876, 13880)),                       # Yellowtail
    (FF, 275, "trophy", span(13907, 13913)),                       # Lobster
    (FF, 276, "trophy", span(13914, 13917)),                       # Mightfish
    # Junk and oddities (section 4.7).
    (FF, 284, "coin", HERO_COINS),
    (FF, 285, "junk", [6301, 6455]),   # Old Teamster's Skull, Old Wagonwheel (Poor)
    (FF, 286, "junk", [6651]),         # CURATION: junk. Broken Wine Bottle, a Common 1H mace
    (FF, 287, "trophy", [6360]),       # CURATION: trophy. Steelscale Crushfish, a fished fish-mace
    (FF, 288, "trophy", [19808]),      # Rockhide Strongfish, an Extravaganza fish (a 1H mace)
    (FF, 289, "treasure", [8350]),     # CURATION: treasure. The 1 Ring, fished from Ironforge lava
    (FF, 114, "other", [288206]),      # Recipe: Draught of Water Walking (read as fished)
    # Quest and event fish (section 4.8). CURATION: the Extravaganza fish are tournament fish, so
    # trophy; Speckled Tastyfish included.
    (FF, 300, "quest", [16967]),       # Feralas Ahi
    (FF, 301, "quest", [16970]),       # Misty Reed Mahi Mahi
    (FF, 302, "quest", [16968]),       # Sar'theris Striker
    (FF, 303, "quest", [16969]),       # Savage Coast Blue Sailfin
    (FF, 304, "trophy", [19807, 19803, 19805, 19806]),
    (FF, 305, "quest", [6717, 6718, 1467, 19975, 286205]),
    # The same IDs in the sibling studies (must agree with the rows above).
    (FF, 112, "coin", HERO_COINS),
    (FF, 125, "fish", [6643, 6647, 8366, 13891, 21243, 13755, 13890]),
    (FF, 125, "trophy", span(13876, 13880)),
    (FA, 168, "fish", [6291, 6289, 6303, 6308, 4603, 8365, 13754, 21071, 21153, 13888]),
    (FA, 169, "trophy", [19803, 19805, 19806]),
    (FA, 170, "trophy", [19808]),
    (FL, 388, "quest", [1467]),        # Spotted Sunfish
]

# Research rows that look like catches but are not fishing loot, with the reason.
EXCLUDED = {
    6299: f"Sickly Looking Fish: no fishing evidence ({FF}:294); The Fishing Log weighs it by design ({FL}:388)",
    274974: f"Jang's Message in a Bottle is bought with Tastyfish, not fished ({FF}:100, {FF}:262)",
    238985: f"Heavy Crate 238985 is a quest item ({FF}:262)",
    4433: f"Waterlogged Envelope: no fishing source found ({FF}:290)",
}


def cited_line(path, line):
    lines = (ROOT / path).read_text(encoding="utf-8").splitlines()
    if not 1 <= line <= len(lines):
        raise SystemExit(f"{path}:{line}: no such line")
    return lines[line - 1]


def line_mentions(text, item_id):
    if re.search(rf"(?<!\d){item_id}(?!\d)", text):
        return True
    for a, b in re.findall(r"(\d+)\s*[\u2013-]\s*(\d+)", text):
        if int(a) <= item_id <= int(b):
            return True
    return False


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def load_table(path, cols):
    out = {}
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        missing = [c for c in ("ID",) + cols if c not in (reader.fieldnames or [])]
        if missing:
            raise SystemExit(f"{path}: missing columns {missing}")
        for row in reader:
            out[int(row["ID"])] = {c: row[c] for c in cols}
    return out


def hero_coin_ids(sparse, item):
    ids = []
    for i in range(HERO_COIN_RANGE[0], HERO_COIN_RANGE[1] + 1):
        s, t = sparse.get(i), item.get(i)
        if not s or not t:
            continue
        if (s["OverallQualityID"] == "0" and t["ClassID"] == "15" and t["SubclassID"] == "0"
                and re.search(r"(Copper|Silver|Gold) Coin$", s["Display_lang"])):
            ids.append(i)
    return ids


def expand_seeds(sparse, item):
    """-> {id: (kind, src)} in seed order; raises on a kind conflict or a bad citation."""
    chosen = {}
    coins = hero_coin_ids(sparse, item)
    for path, line, kind, ids in SEEDS:
        if kind not in KINDS:
            raise SystemExit(f"{path}:{line}: unknown kind {kind}")
        text = cited_line(path, line)
        if ids == HERO_COINS:
            ids = coins
            if not line_mentions(text, HERO_COIN_RANGE[0]) or not line_mentions(text, HERO_COIN_RANGE[1]):
                raise SystemExit(f"{path}:{line} does not cite the hero-coin range")
        for i in ids:
            if not line_mentions(text, i):
                raise SystemExit(f"{path}:{line} does not mention {i}")
            if i in EXCLUDED:
                raise SystemExit(f"{i} is both seeded and excluded")
            src = f"{path}:{line}"
            if i in chosen and chosen[i][0] != kind:
                raise SystemExit(f"{i}: kind {kind} at {src} conflicts with {chosen[i][0]} at {chosen[i][1]}")
            chosen.setdefault(i, (kind, src))
    return chosen


def build_records(chosen, sparse, item):
    records, partial, dropped = [], [], []
    for i, (kind, src) in chosen.items():
        s, t = sparse.get(i), item.get(i)
        if not s and not t:
            dropped.append(i)
            continue
        if not t:
            raise SystemExit(f"{i}: ItemSparse row but no Item row; extend the generator before using it")
        r = {"id": i, "classID": int(t["ClassID"]), "subclassID": int(t["SubclassID"]),
             "icon": int(t["IconFileDataID"]), "kind": kind, "src": src}
        if s:
            r["name"] = s["Display_lang"]
            r["quality"] = int(s["OverallQualityID"])
        else:
            partial.append(i)
        records.append(r)
    order = {k: n for n, k in enumerate(KINDS)}
    records.sort(key=lambda r: (order[r["kind"]], r["id"]))
    return records, sorted(partial), sorted(dropped)


def check_invariants(records):
    """Fail loudly when the client tables disagree with the research counts."""
    coins = [r for r in records if r["kind"] == "coin"]
    metals = {m: sum(1 for r in coins if r.get("name", "").endswith(f"{m} Coin")) for m in ("Copper", "Silver", "Gold")}
    if len(coins) != 44 or metals != {"Copper": 14, "Silver": 13, "Gold": 17}:
        raise SystemExit(f"expected 44 hero coins (14/13/17, {FF}:12); got {len(coins)} {metals}")
    pound = [r for r in records if re.match(r"^\d+ Pound ", r.get("name", ""))]
    if len(pound) != 36 or any(r["kind"] != "trophy" for r in pound):
        raise SystemExit(f"expected 36 'N Pound' trophy fish ({FF}:270-276); got {len(pound)}")
    bloated = [r for r in records if r.get("name", "").startswith("Bloated ")]
    if len(bloated) != 12 or any(r["kind"] != "fish" for r in bloated):
        raise SystemExit(f"expected 12 Bloated fish ({FF}:235-244); got {len(bloated)}")
    missing = [k for k in KINDS if not any(r["kind"] == k for r in records)]
    if missing:
        raise SystemExit(f"no catalog item of kind {missing}")


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def render(records, partial, dropped, hashes, date):
    counts = ", ".join(f"{k} {sum(1 for r in records if r['kind'] == k)}" for k in KINDS)
    out = [
        f"-- GENERATED by tools/gen_catalog.py on {date}. Do not edit by hand: change the seeds there and re-run.",
        "-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01.",
        f"-- Client: WoW Forever build {BUILD}. Tables (wago.tools DB2 CSV exports):",
        f"--   ItemSparse {URLS['ItemSparse']} (sha256 {hashes['ItemSparse']}): name, quality",
        f"--   Item       {URLS['Item']} (sha256 {hashes['Item']}): classID, subclassID, icon",
        "-- Seeds: the tables in docs/research/forever-fishing.md, forever-api.md and fishing-log-addon.md;",
        "-- each item's src is the research file:line its ID came from. Names are enUS: read them at runtime.",
        "-- No ItemSparse row (served by hotfix), so no name or quality here: "
        + (", ".join(str(i) for i in partial) or "none") + ".",
        "-- Dropped (in neither table): " + (", ".join(str(i) for i in dropped) or "none") + ".",
        f"-- Counts: {counts} ({len(records)} items).",
        "local _, ns = ...",
        "",
        "local items = {",
    ]
    kind = None
    for r in records:
        if r["kind"] != kind:
            kind = r["kind"]
            out.append(f"  -- {kind}")
        fields = [f"id = {r['id']}"]
        if "name" in r:
            fields.append(f"name = {lua_str(r['name'])}")
            fields.append(f"quality = {r['quality']}")
        fields += [f"classID = {r['classID']}", f"subclassID = {r['subclassID']}", f"icon = {r['icon']}",
                   f"kind = {lua_str(r['kind'])}", f"src = {lua_str(r['src'])}"]
        out.append("  { " + ", ".join(fields) + " },")
    out += [
        "}",
        "",
        "local byID = {}",
        "for i = 1, #items do byID[items[i].id] = items[i] end",
        "",
        f"ns.Catalog = {{ build = {lua_str(BUILD)}, generated = {lua_str(date)}, items = items, byID = byID }}",
    ]
    return "\n".join(out) + "\n"


def download(url, dest):
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_name(dest.name + ".part")
    req = urllib.request.Request(url, headers={"User-Agent": "gen_catalog.py"})
    with urllib.request.urlopen(req, timeout=120) as resp, open(tmp, "wb") as f:
        length = resp.headers.get("Content-Length")
        if length and int(length) > MAX_DOWNLOAD:
            raise SystemExit(f"{url}: {length} bytes is over the {MAX_DOWNLOAD}-byte cap")
        total = 0
        for chunk in iter(lambda: resp.read(1 << 16), b""):
            total += len(chunk)
            if total > MAX_DOWNLOAD:
                raise SystemExit(f"{url}: over the {MAX_DOWNLOAD}-byte cap")
            f.write(chunk)
    tmp.replace(dest)
    return dest


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--itemsparse", type=Path)
    ap.add_argument("--item", type=Path)
    ap.add_argument("--download", type=Path, metavar="DIR")
    ap.add_argument("--out", type=Path, default=ROOT / "AzerothAquarium" / "Data" / "Catalog.lua")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--date", default=datetime.datetime.now(datetime.timezone.utc).date().isoformat())
    args = ap.parse_args()
    if args.download:
        d = args.download.resolve()
        if d == ROOT or ROOT in d.parents:
            raise SystemExit("--download DIR must be outside the repository")
        args.itemsparse = download(URLS["ItemSparse"], d / "itemsparse" / f"ItemSparse.{BUILD}.csv")
        args.item = download(URLS["Item"], d / "item" / f"Item.{BUILD}.csv")
    if not args.itemsparse or not args.item:
        ap.error("give --itemsparse and --item, or --download DIR")
    sparse = load_table(args.itemsparse, ("Display_lang", "OverallQualityID"))
    item = load_table(args.item, ("ClassID", "SubclassID", "IconFileDataID"))
    chosen = expand_seeds(sparse, item)
    records, partial, dropped = build_records(chosen, sparse, item)
    check_invariants(records)
    hashes = {"ItemSparse": sha256(args.itemsparse), "Item": sha256(args.item)}
    if args.check:
        # Compare everything but the generated-on date: render with the date the file already has.
        current = args.out.read_text(encoding="utf-8") if args.out.exists() else ""
        stamped = re.search(r'generated = "(\d{4}-\d{2}-\d{2})"', current)
        text = render(records, partial, dropped, hashes, stamped.group(1) if stamped else args.date)
        if current != text:
            print(f"{args.out} is out of date; re-run tools/gen_catalog.py", file=sys.stderr)
            return 1
        print(f"{args.out} is up to date ({len(records)} items)")
        return 0
    text = render(records, partial, dropped, hashes, args.date)
    args.out.write_text(text, encoding="utf-8")
    print(f"wrote {args.out}: {len(records)} items; no ItemSparse row: {partial or 'none'}; dropped: {dropped or 'none'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
