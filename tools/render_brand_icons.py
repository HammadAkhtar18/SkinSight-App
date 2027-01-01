"""Rebuild the original SkinSight Cobalt mark for the native/web icon slots.

Optional developer tooling: requires Pillow. Run from repository root.
The UI has the same vector geometry in LensMark in mobile/lib/design.dart.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BLUE = "#3158DB"
WHITE = "#FFFFFF"
SCALE = 4

def icon(dim, mark_fraction=.61):
    width, height = dim
    canvas = Image.new("RGB", (width*SCALE, height*SCALE), BLUE)
    d = ImageDraw.Draw(canvas)
    size = min(canvas.size) * mark_fraction
    ox, oy = (canvas.width-size)/2, (canvas.height-size)/2
    def coord(x,y): return (ox+size*x,oy+size*y)
    stroke=max(1,round(size*.075))
    def line(points):
        pts=[coord(x,y) for x,y in points]
        d.line(pts,fill=WHITE,width=stroke,joint="curve")
        for x,y in (pts[0],pts[-1]):
            r=stroke/2
            d.ellipse((x-r,y-r,x+r,y+r),fill=WHITE)
    for x,y,dx,dy in [(.09,.09,1,1),(.91,.09,-1,1),(.09,.91,1,-1),(.91,.91,-1,-1)]:
        line([(x+.23*dx,y),(x+.06*dx,y),(x+.02*dx,y+.02*dy),(x,y+.06*dy),(x,y+.23*dy)])
    cx,cy=coord(.5,.5)
    r=size*.16
    d.ellipse((cx-r-stroke/2,cy-r-stroke/2,cx+r+stroke/2,cy+r+stroke/2),outline=WHITE,width=stroke)
    r=size*.055
    d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=WHITE)
    return canvas.resize(dim,Image.Resampling.LANCZOS)

def main():
    paths = [
        *ROOT.glob("mobile/android/app/src/main/res/mipmap-*/ic_launcher.png"),
        *ROOT.glob("mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-*.png"),
        ROOT/"mobile/web/favicon.png",
        *ROOT.glob("mobile/web/icons/Icon-*.png"),
    ]
    for path in paths:
        with Image.open(path) as original:
            dim=original.size
        icon(dim, .50 if "maskable" in path.name else .61).save(path,optimize=True)
    icon((512,512)).save(ROOT/"docs/skinsight-cobalt-logo.png",optimize=True)
    print(f"Regenerated {len(paths)} platform icons and brand preview.")

if __name__=="__main__":
    main()
