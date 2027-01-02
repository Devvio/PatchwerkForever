from PIL import Image, ImageDraw, ImageFilter
import sys
S=512
img=Image.new('RGBA',(S,S),(0,0,0,255)); d=ImageDraw.Draw(img)
for y in range(S):
    t=y/S; d.line([(0,y),(S,y)],fill=(int(64-34*t),int(44-22*t),int(30-12*t),255))
def sh(fn):
    l=Image.new('RGBA',(S,S),(0,0,0,0)); fn(ImageDraw.Draw(l)); return l
tunic=[(176,96),(212,84),(256,112),(300,84),(336,96),(430,170),(388,248),(344,222),(350,372),(162,372),(168,222),(124,248),(82,170)]
shadow=sh(lambda q:q.polygon([(x+10,y+14) for x,y in tunic],fill=(0,0,0,170))).filter(ImageFilter.GaussianBlur(10))
img.alpha_composite(shadow)
img.alpha_composite(sh(lambda q:(q.polygon(tunic,fill=(74,128,92,255)),q.polygon([(256,112),(300,84),(336,96),(430,170),(388,248),(344,222),(350,372),(256,372)],fill=(62,110,79,255)),
  q.line(tunic+[tunic[0]],fill=(232,176,75,255),width=11,joint='curve'),q.line([(256,118),(256,366)],fill=(232,176,75,255),width=7),
  q.line([(164,336),(349,336)],fill=(232,176,75,255),width=7))))
# a patch on it, shaped like a heart
def heart(q,cx,cy,r,fill):
    q.ellipse([cx-2*r,cy-r*1.5,cx,cy+r*.5],fill=fill); q.ellipse([cx,cy-r*1.5,cx+2*r,cy+r*.5],fill=fill)
    q.polygon([(cx-1.86*r,cy),(cx+1.86*r,cy),(cx,cy+2.1*r)],fill=fill)
img.alpha_composite(sh(lambda q:heart(q,318,262,36,(40,20,14,255))))
img.alpha_composite(sh(lambda q:heart(q,318,261,29,(214,84,70,255))))
# an open hand below
hand=(226,178,138,255)
img.alpha_composite(sh(lambda q:(q.rounded_rectangle([96,404,416,452],24,fill=(0,0,0,150)),q.rounded_rectangle([100,396,412,440],22,fill=hand),
  q.polygon([(100,418),(60,372),(84,354),(150,400)],fill=hand))))
d=ImageDraw.Draw(img); d.rectangle([6,6,S-7,S-7],outline=(232,176,75,255),width=12)
small=img.resize((64,64),Image.LANCZOS).convert('RGBA')
img.resize((256,256),Image.LANCZOS).save(sys.argv[2]); small.save(sys.argv[1])
