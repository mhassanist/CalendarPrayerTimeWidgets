#!/usr/bin/env python3
"""Rebuilds the city list the app searches, from GeoNames (CC BY 4.0).

Each line: id, name, region, country code, latitude, longitude, time zone, search text.
Lines are sorted by population. Search text holds every name as " | name | name | ",
folded the same way as CityStore.fold in the app.
"""

import io
import unicodedata
import urllib.request
import zipfile
from pathlib import Path

BASE = "https://download.geonames.org/export/dump/"
OUTPUT = Path(__file__).parent.parent / "Sources/CalendarPrayerWidgets/Resources/cities.tsv"
# Parts of cities, and places that are historical, abandoned or destroyed.
SKIPPED_FEATURES = {"PPLX", "PPLH", "PPLQ", "PPLW", "PPLCH"}
MANY_NAMES_POPULATION = 100_000


def download(name: str) -> bytes:
    with urllib.request.urlopen(BASE + name) as response:
        return response.read()


def fold(text: str) -> str:
    text = unicodedata.normalize("NFKD", text).lower()
    text = "".join(c for c in text if unicodedata.category(c) != "Mn")
    text = text.replace("ة", "ه").replace("ى", "ي")
    return " ".join("".join(c if c.isalnum() else " " for c in text).split())


def is_arabic(text: str) -> bool:
    return any("\u0600" <= c <= "\u06ff" for c in text)


def main() -> None:
    regions = dict(
        line.split("\t")[:2] for line in download("admin1CodesASCII.txt").decode().splitlines()
    )
    countries = {
        fields[0]: fields[4]
        for line in download("countryInfo.txt").decode().splitlines()
        if not line.startswith("#")
        for fields in [line.split("\t")]
    }
    archive = zipfile.ZipFile(io.BytesIO(download("cities5000.zip")))
    rows = [line.split("\t") for line in archive.read("cities5000.txt").decode().splitlines()]
    rows = [row for row in rows if row[7] not in SKIPPED_FEATURES and row[17]]
    rows.sort(key=lambda row: -int(row[14] or 0))

    lines = []
    for row in rows:
        country = row[8]
        population = int(row[14] or 0)
        region = regions.get(f"{country}.{row[10]}", "")
        others = [n for n in row[3].split(",") if population >= MANY_NAMES_POPULATION or is_arabic(n)]
        names = [row[1], row[2], *others, region, countries.get(country, ""), country]
        folded = list(dict.fromkeys(filter(None, map(fold, names))))
        search = " | " + " | ".join(folded) + " | "
        fields = [row[0], row[1], region, country, row[4], row[5], row[17], search]
        lines.append("\t".join(fields))
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(lines)} cities, {OUTPUT.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
