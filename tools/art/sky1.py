import numpy as np
from PIL import Image
W,H=3600,2400
rng=np.random.default_rng(4)
def noise(w,h,sx,sy,o=6,seed=0):
    r=np.random.default_rng(seed); out=np.zeros((h,w),np.float32); a=1.0; t=0
    for i in range(o):
        gw,gh=max(2,int(w/sx*2**i)+2),max(2,int(h/sy*2**i)+2)
        g=Image.fromarray(r.random((gh,gw)).astype(np.float32)).resize((w,h),Image.BICUBIC)
        out+=a*np.asarray(g); t+=a; a*=.52
    return out/t
y=np.linspace(0,1.22,H)[:,None]; x=np.linspace(0,1,W)[None,:]
stops=[(0,(20,52,104)),(.25,(44,92,150)),(.45,(112,146,182)),(.60,(214,178,158)),(.72,(255,184,116)),(.82,(255,206,140)),(1,(255,220,170))]
col=np.stack([np.interp(y[:,0],[s[0] for s in stops],[s[1][c] for s in stops]) for c in range(3)],-1)[:,None,:].repeat(W,1)/255
sun=(.90,.795); d=np.sqrt(((x-sun[0])*1.5)**2+((y-sun[1]))**2)
glow=np.exp(-d*5.5)[...,None]*np.array([1,.72,.36])*.75+np.exp(-d*22)[...,None]*np.array([1,.9,.7])*.9
col=col+glow
# 별
st=(rng.random((H,W))>2)*np.clip(1-y*2.1,0,1)*rng.random((H,W)); s=Image.fromarray((st*255).astype(np.uint8)); 
import PIL.ImageFilter as F
col+=np.asarray(s.filter(F.GaussianBlur(1.3)),np.float32)[...,None]/255*5
# 구름: 옆으로 길게, 해 쪽 가장자리가 밝다
n=noise(W,H,1500,230,7,12); n2=noise(W,H,900,110,6,21)
c=np.clip((n*.7+n2*.3-.50+.10*np.exp(-((y-.52)/.20)**2))*5.0,0,1)*np.clip((y-.10)*3,0,1)*np.clip((.86-y)*9,0,1)
sh=np.roll(c,(-26,-14 if sun[0]<.5 else 14),(0,1)); rim=np.clip(c-sh,0,1)
base=np.stack([np.interp(y[:,0],[0,.4,.7,.85],[v[k] for v in ((120,140,176),(176,160,176),(240,160,120),(255,200,140))]) for k in range(3)],-1)[:,None,:]/255
cc=base*(.72+.35*np.clip(1-c,0,1)[...,None])+rim[...,None]*np.array([1.2,.72,.42])*1.0+np.exp(-d*4)[...,None]*np.array([.35,.2,.08])
al=(c*.86)[...,None]; col=col*(1-al)+cc*al
col=1-np.exp(-np.clip(col,0,None)*1.25); col=col/ (1-np.exp(-1.25*1.15)); 
col=col[:,:3540]
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('sky1.png')
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).resize((900,600)).save('sky1_s.jpg')
