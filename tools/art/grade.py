import numpy as np
from PIL import Image, ImageFilter
def g(src,dst,size,q):
    im=Image.open(src).convert('RGB').resize(size,Image.LANCZOS); a=np.asarray(im,np.float32)/255
    if size[1]>size[0]:
        # 하늘 그림을 내려서 생긴 위쪽 빈 띠는 바로 아래 하늘을 뒤집어 잇는다
        n=int(size[1]*.058); a=a.copy(); a[:n]=a[n:2*n][::-1]; im=Image.fromarray((a*255).astype(np.uint8))
    b=np.asarray(im.filter(ImageFilter.GaussianBlur(size[1]*.012)),np.float32)/255
    a=1-(1-a)*(1-np.clip(b-.62,0,1)*.35)
    h,w=a.shape[:2]; y,x=np.mgrid[-1:1:h*1j,-1:1:w*1j]; v=1-.34*np.clip((x**2*.8+y**2*.9)-.35,0,1)
    a=a*v[...,None]; a=np.clip(a,0,1); a=a*a*(3-2*a)*.28+a*.72
    a+=np.random.default_rng(1).normal(0,.006,a.shape)
    Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(dst,quality=q,optimize=True,progressive=True)
g('W.png','poster.jpg',(1920,1080),82); g('P.png','poster_tall.jpg',(1080,1926),80)
l=Image.open('logo.png'); l.resize((1000,350),Image.LANCZOS).quantize(200,method=Image.Quantize.FASTOCTREE).save('logo_web.png',optimize=True)
W=Image.new('RGB',(1720,900)); W.paste(Image.open('poster.jpg').resize((1200,675)),(0,0)); W.paste(Image.open('poster_tall.jpg').resize((505,900)),(1210,0))
k=l.resize((560,196)); W.paste(k,(60,20),k); k=l.resize((440,154)); W.paste(k,(1242,40),k); W.save('c.jpg')
