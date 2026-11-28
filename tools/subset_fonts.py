"""Subset the OFL source fonts down to the glyphs Q.E.D. 49 actually uses.

Usage:
    python tools/subset_fonts.py <dir holding the source .ttf files>

Source fonts (SIL OFL 1.1, from github.com/google/fonts) are NOT committed; only the
subsets in assets/fonts/ are. Re-run after adding UI strings or translations.
Then run `godot --headless --path . --import` until it exits 0: Godot 4.6 can segfault on the
first reimport of a replaced .ttf, and the next run completes.

The OFL forbids modified fonts from using a Reserved Font Name ("Nanum"), so every
subset is published under a new family name.
"""
import pathlib
import string
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "fonts"

# source file -> (new family, style, output file)
FONTS = {
    "NanumMyeongjo-Regular.ttf": ("QED Myeongjo", "Regular", "QEDMyeongjo-Regular.ttf"),
    "NanumMyeongjo-Bold.ttf": ("QED Myeongjo", "Bold", "QEDMyeongjo-Bold.ttf"),
    "Gaegu-Bold.ttf": ("QED Hand", "Bold", "QEDHand-Bold.ttf"),
    # Japanese fallbacks: kana and kanji the Korean faces lack (UWPalette wires them as fallbacks).
    "ZenOldMincho-Regular.ttf": ("QED Mincho JP", "Regular", "QEDMinchoJP-Regular.ttf"),
    "ZenOldMincho-Bold.ttf": ("QED Mincho JP", "Bold", "QEDMinchoJP-Bold.ttf"),
    "Yomogi-Regular.ttf": ("QED Hand JP", "Regular", "QEDHandJP-Regular.ttf"),
}

# Text the game can show: source strings plus translation tables.
TEXT_GLOBS = ["scripts/**/*.gd", "scenes/**/*.tscn", "assets/i18n/*.csv"]
EXTRA = "–—…‘’“”·−×÷①②③④⑤⑥⑦⑧⑨✓✗∎→←↑↓○●□■◇⋄°"


def used_chars() -> str:
    chars = set(string.printable) | set(EXTRA)
    for pattern in TEXT_GLOBS:
        for path in ROOT.glob(pattern):
            chars |= set(path.read_text(encoding="utf-8", errors="ignore"))
    return "".join(sorted(c for c in chars if c.isprintable() or c == " "))


def rename(font: TTFont, family: str, style: str) -> None:
    full = f"{family} {style}"
    ps = f"{family.replace(' ', '')}-{style}"
    for rec in font["name"].names:
        new = {1: family, 2: style, 3: f"{ps};QED49", 4: full, 6: ps, 16: family, 17: style}.get(rec.nameID)
        if new is not None:
            rec.string = new


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    src_dir = pathlib.Path(sys.argv[1])
    text = used_chars()
    for src_name, (family, style, out_name) in FONTS.items():
        src = src_dir / src_name
        if not src.exists():
            sys.exit(f"missing source font: {src}")
        opts = subset.Options()
        opts.layout_features = ["*"]
        opts.name_IDs = ["*"]
        opts.name_languages = ["*"]
        opts.notdef_outline = True
        opts.hinting = False  # subset hint programs crashed Godot 4.6's importer
        opts.drop_tables += ["DSIG"]  # the signature is invalid once the font is modified
        font = TTFont(src)
        sub = subset.Subsetter(opts)
        sub.populate(text=text)
        sub.subset(font)
        rename(font, family, style)
        out = OUT / out_name
        font.save(out)
        print(f"{out.relative_to(ROOT)}: {out.stat().st_size // 1024} KB, {len(font.getGlyphOrder())} glyphs")


if __name__ == "__main__":
    main()
