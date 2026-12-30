"""Build only the private seed for the reviewed 15-page DATURA pre-production layout."""
from pathlib import Path
import hashlib
import json
import re
import subprocess

folder = Path(__file__).resolve().parents[1] / "Seed" / "Private"
script, = folder.glob("*.fadein")
pdf, = folder.glob("*.pdf")
extract = '''
import Foundation
import PDFKit
guard let pdf = PDFDocument(url: URL(fileURLWithPath: CommandLine.arguments[1])),
      pdf.pageCount == 15 else { exit(1) }
let pages = (0..<15).map { pdf.page(at:$0)?.string ?? "" }
FileHandle.standardOutput.write(try JSONEncoder().encode(pages))
'''
raw = subprocess.check_output(["xcrun", "swift", "-", str(pdf)], input=extract.encode())
pages = [""] + [re.sub(r"-\n", "-", page).strip().removesuffix("\n"+str(i))
                for i, page in enumerate(json.loads(raw), 1)]

def clean(text):
    return " ".join(text.split())

def numbers(text):
    result = []
    for part in text.split(","):
        bounds = [int(v) for v in part.strip().split("–")]
        result.extend(range(bounds[0], bounds[-1]+1))
    return result

def source(path):
    return {"filename": path.name, "digest": hashlib.sha256(path.read_bytes()).hexdigest()}

data = dict(script=source(script), pdf=source(pdf), scenes=[], props=[], locations=[], casting=[])
labels = ["Setting:", "Complexity:", "Cast", "Extras", "Location", "Props", "Vehicles", "Costumes",
          "Makeup", "Set dressing", "Sound", "Special equipment", "Stunts / safety", "Continuity",
          "Post-production", "Permissions"]
for number in range(3, 12):
    page = pages[number-1]
    if not page.startswith(("01. Scene Breakdown\n" if number == 3 else "") + f"Scene {number:02} "):
        raise ValueError("Scene order changed. Review the breakdown before importing.")
    parts = re.split(r"^(" + "|".join(map(re.escape, labels)) + r") ", page, flags=re.M)
    if parts[1::2] != (labels[:-1] if number == 3 else labels):
        raise ValueError(f"Review the row labels for scene {number}")
    data["scenes"].append([dict(label=key.rstrip(":"), text=clean(text))
                           for key, text in zip(parts[1::2], parts[2::2])])

# Row order and scene ranges reviewed against pages 11–12. Keep each sourcing note intact.
inventory = clean(pages[11].split("continuity\n",1)[1] + " " + pages[12])
rows = re.split(r" (\d\d(?:–\d\d)?(?:, \d\d(?:–\d\d)?)*(?: as listed)?) ", inventory)
starts = ["Hero phone", "Hero watch", "Backpack", "Prop cash", "Apartment paperwork",
          "Apartment search", "Elevator and", "Moped and", "Street and", "Hostage reveal",
          "Wardrobe duplicates", "Makeup and", "Practical lighting"]
if len(rows) != 27:
    raise ValueError("Review inventory groups and scene ranges")
for i, start in enumerate(starts):
    name = rows[2*i]
    if not name.startswith(start):
        raise ValueError("Inventory row order changed")
    note = rows[2*i+2]
    if i+1 < len(starts):
        end = note.rindex(starts[i+1])
        note, rows[2*i+2] = note[:end].strip(), note[end:]
    # The continuity note identifies separate bags. Keep the group instructions on both.
    items = [("Backpack", [3,4]), ("Duffel bag", [2,*range(4,12)])] if i == 2 else [
        (name, numbers(rows[2*i+1]))]
    for title, links in items:
        data["props"].append(dict(name=title, notes=note, scenes=links))

locations = clean(pages[13]).split("Actual Location ",1)[1]
for i in range(1,19):
    prefix = f"{i} "
    if not locations.startswith(prefix):
        raise ValueError("Review the location rows")
    boundary = fr"(?= {i+1} )" if i < 18 else "$"
    match = re.match(r"(.+?) (\d+(?:–\d+)?)" + boundary, locations[len(prefix):])
    if not match:
        raise ValueError(f"Review location {i}")
    links = numbers(match[2])
    if i == 9:
        links.insert(0,2)  # Streetlamp explicitly shared with Scene 02
    data["locations"].append(dict(name=match[1], scenes=links))
    locations = locations[len(prefix)+match.end():].strip()
for row in pages[14].splitlines()[2:]:
    match = re.fullmatch(r"(.+?) (Lead actor|Supporting actor|Physical appearance and voice|Voice actor)",row)
    if not match:
        raise ValueError("Review casting entries before importing")
    data["casting"].append(dict(character=match[1], requirement=match[2]))
if len(data["casting"]) != 7:
    raise ValueError("Casting count changed")
out = folder / "index.json"
out.with_suffix(".tmp").write_text(json.dumps(data, ensure_ascii=False, indent=2))
out.with_suffix(".tmp").replace(out)
print("Prepared local seed.", {k:len(data[k]) for k in ("scenes","props","locations","casting")})
