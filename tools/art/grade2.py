# 첫 화면 그림 네 장을 다듬어 저장한다: 가장자리를 살짝 어둡게, 대비를 조금, 용량을 줄여서
import numpy as np
from PIL import Image, ImageFilter
def g(src,dst,size,q,bloom=.3,con=.24):
    im=Image.open(src).convert('RGB').resize(size,Image.LANCZOS); a=np.asarray(im,np.float32)/255
    b=np.asarray(im.filter(ImageFilter.GaussianBlur(size[1]*.012)),np.float32)/255
    a=1-(1-a)*(1-np.clip(b-.62,0,1)*bloom)
    h,w=a.shape[:2]; y,x=np.mgrid[-1:1:h*1j,-1:1:w*1j]; a=a*(1-.30*np.clip((x**2*.8+y**2*.9)-.35,0,1))[...,None]
    a=np.clip(a,0,1); a=a*a*(3-2*a)*con+a*(1-con)
    Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(dst,quality=q,optimize=True,progressive=True)
O='/home/claude/repo/assets/intro/'
for i,(n,bl) in enumerate([('S',.2),('G',.0),('N',.25),('M',.25)],1):
    g(n+'w.png',O+f'poster{i}.jpg',(1600,900),78,bl); g(n+'t.png',O+f'poster{i}_tall.jpg',(1000,1778),76,bl)
W=Image.new('RGB',(1990,1150)); 
for i in range(4):
    W.paste(Image.open(O+f'poster{i+1}.jpg').resize((640,360)),((i%2)*650,(i//2)*370)); W.paste(Image.open(O+f'poster{i+1}_tall.jpg').resize((225,400)),(i*235,745))
W.save('/tmp/c.jpg')
