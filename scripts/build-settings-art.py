"""Draw the TinyUI settings atlas. Developer-only dependency: Pillow."""
from math import pi, sin, cos
from pathlib import Path
from random import Random
import struct
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parents[1] / 'TinyUI' / 'Artwork.tga'
atlas = Image.new('RGBA', (512, 512))
white = (255, 255, 255, 255)

def icon(index):
    canvas = Image.new('RGBA', (192, 192))
    brush = ImageDraw.Draw(canvas)
    def line(*xy):
        points = [(x * 8, y * 8) for x,y in zip(xy[::2],xy[1::2])]
        brush.line(points, fill=white, width=14, joint='curve')
        for x,y in points:
            brush.ellipse((x-6, y-6, x+6, y+6), fill=white)
    def circle(x, y, radius):
        brush.ellipse(tuple(int(n*8) for n in (x-radius, y-radius, x+radius, y+radius)), outline=white, width=14)
    if index == 0:  # overview
        for x,y in ((3,3),(13.5,3),(3,13.5),(13.5,13.5)):
            brush.rounded_rectangle((x*8,y*8,(x+7.5)*8,(y+7.5)*8),radius=11,outline=white,width=14)
    elif index == 1:  # trinkets
        line(3,8,7,3,17,3,21,8,12,21,3,8,21,8)
        line(8,8,12,3,16,8,12,21,8,8)
    elif index == 2:  # ranged
        circle(12,12,8)
        for p in ((12,2,12,7),(12,17,12,22),(2,12,7,12),(17,12,22,12)): line(*p)
        circle(12,12,1.8)
    elif index == 3:  # wings
        line(2,5,9,8,12,12,15,8,22,5,20,11,16,13,19,13,15,17,12,20,9,17,5,13,8,13,4,11,2,5)
    elif index == 4:  # wheel
        circle(12,12,9.5)
        line(12,5.5,14,10,18.5,12,14,14,12,18.5,10,14,5.5,12,10,10,12,5.5)
    elif index == 5:  # magic
        line(4,20,14,10,11,7,1.8,17.5,4,20)
        line(17,2,18.5,5.5,22,7,18.5,8.5,17,12,15.5,8.5,12,7,15.5,5.5,17,2)
        line(18,16,18,21); line(15.5,18.5,20.5,18.5)
    elif index == 6:  # speech
        line(3,4,21,4,21,17,11,17,6,21,6,17,3,17,3,4)
        line(7,9,17,9); line(7,12.5,13,12.5)
    elif index == 7:  # list
        line(8,5,4,5,4,21,20,21,20,5,16,5); line(8,3,16,3,16,7,8,7,8,3)
        line(8,13,11,16,16,10.5)
    elif index == 8:  # pulse
        line(2,13,7,13,10,4,14,20,17,11,22,11)
    elif index == 9:  # minimap
        circle(12,12,9.6);line(16.5,6.5,14,14,7,17,10,10,16.5,6.5)
    elif index == 10:  # settings
        for y,x in ((5,8),(12,16),(19,10)):
            line(3,y,x-2,y);line(x+2,y,21,y);circle(x,y,2.4)
    elif index == 11:
        line(6,6,18,18);line(6,18,18,6)
    elif index in (12,13):
        brush.rounded_rectangle((20,20,172,172),radius=29,fill=white if index==13 else None,outline=white,width=12)
        if index==13:
            brush.line([(52,96),(85,127),(142,63)],fill=(0,0,0,0),width=18,joint='curve')
    elif index in (14,15):
        points=[]
        for i in range(10):
            a=i*pi/5; r=82 if i%2==0 else 40
            points.append((96+sin(a)*r,99-cos(a)*r))
        if index==15: brush.polygon(points,fill=white)
        else: brush.line(points+[points[0]],fill=white,width=13,joint='curve')
    atlas.paste(canvas.resize((60,60),Image.Resampling.LANCZOS),((index%8)*64+2,(index//8)*64+2))

for i in range(16): icon(i)

# Small faceted north star with a broken brass compass ring.
badge = Image.new('RGBA', (512,512))
pen = ImageDraw.Draw(badge)
for start in range(0,360,90):
    pen.arc((57,57,455,455),start+10,start+80,fill='#e9c586',width=13)
    pen.arc((83,83,429,429),start+23,start+67,fill='#ac915f',width=6)
for i in range(8):
    angle=i*pi/4
    def polar(r, delta=0):
        return (256+r*sin(angle+delta),256-r*cos(angle+delta))
    outer = polar(249 if not i%2 else 167)
    pen.polygon([outer,polar(88,-pi/8),(256,256)],fill='#a0f7e6' if not i%2 else '#ffe5ab')
    pen.polygon([outer,polar(88,pi/8),(256,256)],fill='#319b9d' if not i%2 else '#b8874c')
pen.polygon([(256,186),(326,256),(256,326),(186,256)],fill='#102330')
pen.polygon([(256,210),(302,256),(256,302),(210,256)],fill='#ffe2a8')
atlas.paste(badge.resize((124,124),Image.Resampling.LANCZOS),(2,130))

# Alpine silhouette for the lower edge of the navigation column.
rng=Random(204)
land=Image.new('RGBA',(1024,500))
pen=ImageDraw.Draw(land)
for y in range(500):
    f=y/500
    pen.line((0,y,1024,y),fill=(14,60,77,int(225*f**1.5)))
for i in range(96):
    x,y=rng.randrange(1024),rng.randrange(45,372)
    pen.ellipse((x,y,x+3,y+3),fill=(191,228,229,rng.randrange(42,140)))
for n,(levels,color) in enumerate([
        ([260,212,280,227,180,130,212,187,224,142,186,64,116,210,147,204,149],(43,96,110,135)),
        ([168,206,250,182,253,276,310,285,247,272,199,240,154,223,146,118,84],(29,74,95,225)),
        ([213,253,296,305,353,373,349,336,370,335,298,314,271,228,263,240,213],(18,52,70,246)),
        ([315,335,336,386,388,404,425,413,411,430,412,396,375,363,344,332,272],(10,28,43,255))]):
    for x in range(1024):
        i=x//64
        y=levels[i]+(levels[i+1]-levels[i])*(x%64)/64+6*sin(.15*x)+3*sin(.7*x)+rng.uniform(-6,6)
        pen.line((x,y,x,500),fill=color)
        if n>=2 and rng.random()<0.10:
            size=rng.randrange(15,55)
            for j in range(3):
                point=y-size+j*.24*size
                pen.polygon([(x,point),(x-size*.16,point+size*.58),(x+size*.16,point+size*.58)],fill=color)
atlas.paste(land.resize((508,248),Image.Resampling.LANCZOS),(2,260))
header=struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,512,512,32,8)
out.write_bytes(header+atlas.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes("raw","BGRA"))
