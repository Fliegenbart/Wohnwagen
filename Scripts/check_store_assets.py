"""Verify the offline store preview assets and the local links of the Pages site."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit

store = Path(__file__).resolve().parents[1] / "App-Store"


class Links(HTMLParser):
    def handle_starttag(self, tag, attrs):
        for name, value in attrs:
            if name in ("src", "href") and value:
                url = urlsplit(value)
                if not url.scheme and not url.netloc and url.path:
                    assert (self.path.parent / url.path).is_file(), (self.path, value)


def jpeg_size(path):
    data = path.read_bytes()
    assert data.startswith(b"\xff\xd8") and data.endswith(b"\xff\xd9"), path
    offset = 2
    while offset + 10 < len(data):
        marker = data[offset:offset+2]
        if marker in (b"\xff\xc0", b"\xff\xc1", b"\xff\xc2"):
            assert data[offset+9] == 3, path
            height = int.from_bytes(data[offset+5:offset+7], "big")
            width = int.from_bytes(data[offset+7:offset+9], "big")
            return width, height
        offset += 2 + int.from_bytes(data[offset+2:offset+4], "big")
    raise ValueError(path)


for lang in ("de", "en", "fr", "nl"):
    for page in ("index" if lang == "en" else lang, "privacy-" + lang):
        doc = store / "Website" / (page + ".html")
        assert f'lang="{lang}"' in doc.read_text(encoding="utf-8"), doc
    for folder, size in (("Screenshots-63", (1206, 2622)), ("Screenshots", (1320, 2868))):
        for i, screen in enumerate(("home", "weight", "checklists", "costs", "logbook"), 1):
            image = store / folder / lang / f"{i}-{screen}.jpg"
            assert jpeg_size(image) == size, image
            # A launch screen can still have exactly the requested pixel dimensions.
            if folder == "Screenshots-63":
                assert image.stat().st_size > 100_000, f"Inspect for blank capture: {image}"

for page in [store / "Vorschau.html", *(store / "Website").glob("*.html")]:
    parser = Links()
    parser.path = page
    parser.feed(page.read_text(encoding="utf-8"))
    parser.close()
print("Verified 40 screenshots, the preview and four support and privacy page pairs.")
