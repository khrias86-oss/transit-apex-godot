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
stops=[(0,(12,18,48)),(.25,(34,34,84)),(.45,(96,58,112)),(.60,(196,92,104)),(.72,(250,142,84)),(.82,(255,196,120)),(1,(255,214,150))]
col=np.stack([np.interp(y[:,0],[s[0] for s in stops],[s[1][c] for s in stops]) for c in range(3)],-1)[:,None,:].repeat(W,1)/255
sun=(.90,.795); d=np.sqrt(((x-sun[0])*1.5)**2+((y-sun[1]))**2)
glow=np.exp(-d*5.5)[...,None]*np.array([1,.72,.36])*.75+np.exp(-d*22)[...,None]*np.array([1,.9,.7])*.9
col=col+glow
# 별
st=(rng.random((H,W))>.99965)*np.clip(1-y*2.1,0,1)*rng.random((H,W)); s=Image.fromarray((st*255).astype(np.uint8)); 
import PIL.ImageFilter as F
col+=np.asarray(s.filter(F.GaussianBlur(1.3)),np.float32)[...,None]/255*5
# 달
mx,my,mr=.745*W,.265*H,290
X,Y=np.arange(W)[None,:]-mx,np.arange(H)[:,None]-my; r=np.sqrt(X**2+Y**2)
mask=np.clip((mr-r)/2.5,0,1)[...,None]
z=np.sqrt(np.clip(1-(r/mr)**2,0,1)); light=np.clip((-X*.55+Y*.62)/mr*.75+z*.62+.08,0,1)
tex=noise(W,H,420,420,6,9)*.55+noise(W,H,120,120,4,3)*.45; mare=np.clip((tex-.47)*7,0,1)
cr=np.ones((H,W),np.float32)
for _ in range(70):
    a=rng.random()*6.283; q=np.sqrt(rng.random())*mr*.97; cx,cy=mx+np.cos(a)*q,my+np.sin(a)*q; R=rng.pareto(2.2)*7+4; R=min(R,46)
    x0,x1,y0,y1=int(cx-R*2),int(cx+R*2),int(cy-R*2),int(cy+R*2)
    yy,xx=np.mgrid[y0:y1,x0:x1]; dd=np.hypot(xx-cx,yy-cy)/R
    cr[y0:y1,x0:x1]*=1-.10*np.exp(-(dd/.7)**4)+.09*np.exp(-((dd-1)/.16)**2)
moon=(light*(.50+.50*mare)*cr)[...,None]*np.array([1.0,.93,.86])*0.92
col=col*(1-mask)+(col*.45+moon)*mask
col+=(np.exp(-np.clip(r-mr,0,None)/210)*.17*(r>mr))[...,None]*np.array([1,.9,.86])
# 구름: 옆으로 길게, 해 쪽 가장자리가 밝다
n=noise(W,H,1500,230,7,12); n2=noise(W,H,900,110,6,21)
c=np.clip((n*.7+n2*.3-.50+.10*np.exp(-((y-.52)/.20)**2))*5.0,0,1)*np.clip((y-.10)*3,0,1)*np.clip((.86-y)*9,0,1)
sh=np.roll(c,(-26,-14 if sun[0]<.5 else 14),(0,1)); rim=np.clip(c-sh,0,1)
base=np.stack([np.interp(y[:,0],[0,.4,.7,.85],[v[k] for v in ((60,54,100),(112,66,112),(214,104,92),(255,176,110))]) for k in range(3)],-1)[:,None,:]/255
cc=base*(.72+.35*np.clip(1-c,0,1)[...,None])+rim[...,None]*np.array([1.2,.72,.42])*1.0+np.exp(-d*4)[...,None]*np.array([.35,.2,.08])
al=(c*.86)[...,None]; col=col*(1-al)+cc*al
col=1-np.exp(-np.clip(col,0,None)*1.25); col=col/ (1-np.exp(-1.25*1.15)); 
col=col[:,:3540]
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('sky.png')
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).resize((900,600)).save('sky_s.jpg')
