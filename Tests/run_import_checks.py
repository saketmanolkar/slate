"""Generate temporary, synthetic Open Screenplay Format fixtures for the Swift checks."""
import subprocess
import tempfile
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as temp:
    folder = Path(temp)

    def archive(name, xml, member="document.xml", method=zipfile.ZIP_DEFLATED):
        with zipfile.ZipFile(folder / (name + ".fadein"), "w", method) as out:
            out.writestr(member, xml)

    def paragraph(style, text):
        return f'<para><style basestyle="{style}"/><text>{text}</text></para>'

    def screenplay(lines):
        body = "".join(paragraph("Scene Heading", heading) + paragraph("Dialogue", line)
                       for heading, line in lines)
        return "<document><paragraphs>" + body + "</paragraphs><titlepage>" + \
            paragraph("Scene Heading", "IGNORE") + "</titlepage></document>"

    a = ("INT. ROOM", "First line &amp; second line")
    b = ("INT. ROOM", "Same room, different day.")
    c = ("EXT. STREET", "A passing car.")
    archive("base", screenplay([a, b, c]), method=zipfile.ZIP_STORED)
    archive("revision", screenplay([b, ("EXT. PARK", "Brand new"), ("INT. ROOM", "Revised line")]))
    archive("ambiguous", screenplay([b, b]))
    archive("invalid-xml", "<document><paragraphs>")
    archive("invalid-empty", screenplay([]))
    archive("invalid-path", screenplay([a]), "../document.xml")
    archive("invalid-entity", '<!DOCTYPE document [<!ENTITY e "text">]>' + screenplay([a]))
    archive("invalid-large", "x" * 8388609)
    data = bytearray((folder / "base.fadein").read_bytes())
    data[data.index(b"First line")] ^= 1
    (folder / "invalid-crc.fadein").write_bytes(data)
    (folder / "invalid-truncated.fadein").write_bytes(data[:-20])
    exe = folder / "checks"
    sources = [root / "Shared" / (name + ".swift") for name in
               ("Workspace", "Film", "LocalStore", "FadeIn", "Revision")]
    subprocess.run(["xcrun", "swiftc", *sources, root / "Tests/ImportChecks.swift", "-o", exe], check=True)
    subprocess.run([exe, folder, root / "Seed/Private"], check=True)
