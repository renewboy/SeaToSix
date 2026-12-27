"""Build the UI subset from the Google Fonts Noto Sans SC variable font with FontTools."""
from pathlib import Path
import sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1] / "godot"
PAGES = "已同步本机收藏仅本次游玩看海起风街口涨潮铁皮浪晾衣巷有人把太阳夹走了落日晚饭回声楼梯间整栋楼是一枚海螺墙上夏天揭开时间你拉好那头一二三四五六层，、？！。…·。「」0123456789 "
if __name__ == "__main__":
    words = PAGES + "".join(f.read_text() for f in ROOT.rglob("*.gd") if ".godot" not in f.parts)
    face = TTFont(Path(sys.argv[1]) / "NotoSansSC.ttf")
    cut = subset.Subsetter()
    cut.populate(text=words)
    cut.subset(face)
    missing = sorted({ch for ch in words if ord(ch) >= 0x3000 and ord(ch) not in face.getBestCmap()})
    if missing:
        raise ValueError("Missing glyphs: " + "".join(missing))
    for weight, name in [(510, "letter"), (710, "display")]:
        font = instantiateVariableFont(face, {"wght": weight})
        font.save(ROOT / "ui" / (name + ".ttf"))
