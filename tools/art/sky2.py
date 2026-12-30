# 밤하늘(푸른 저녁)과 달 하늘(별과 지구)
import numpy as np
from PIL import Image, ImageFilter as F
def blur(a,r):
    k=np.exp(-.5*(np.arange(-int(3*r),int(3*r)+1)/r)**2); k/=k.sum()
    for ax in (0,1): a=np.apply_along_axis(np.convolve,ax,a,k,'same')
    return a.astype(np.float32)
W,H=3540,2400
def noise(w,h,sx,sy,o=6,seed=0):
    r=np.random.default_rng(seed); out=np.zeros((h,w),np.float32); a=1.0; t=0
    for i in range(o):
        gw,gh=max(2,int(w/sx*2**i)+2),max(2,int(h/sy*2**i)+2)
        g=Image.fromarray(r.random((gh,gw)).astype(np.float32)).resize((w,h),Image.BICUBIC)
        out+=a*np.asarray(g); t+=a; a*=.52
    return out/t
def stars(n,seed,big=.02):
    r=np.random.default_rng(seed); im=np.zeros((H,W,3),np.float32)
    x=r.integers(3,W-3,n); y=r.integers(3,H-3,n); m=r.pareto(2.2,n)*.16+.05
    tint=np.stack([.8+.2*r.random(n),.86+.1*r.random(n),.8+.2*r.random(n)],-1)
    for i in range(n): im[y[i],x[i]]+=min(m[i],3)*tint[i]
    b=np.stack([blur(im[...,c],1.1) for c in range(3)],-1)*7
    g=np.stack([blur(np.where(im[...,c]>.9,im[...,c],0),7) for c in range(3)],-1)*40
    return b+g
def save(col,name):
    Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save(name+'.png')
    Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).resize((900,610)).save(name+'_s.jpg')
y=np.linspace(0,1,H)[:,None]; x=np.linspace(0,1,W)[None,:]
# ── 푸른 저녁
st=[(0,(5,11,34)),(.3,(12,28,72)),(.5,(28,60,120)),(.62,(74,96,146)),(.70,(190,130,118)),(.76,(255,168,96)),(1,(255,176,110))]
c=np.stack([np.interp(y[:,0],[s[0] for s in st],[s[1][k] for s in st]) for k in range(3)],-1)[:,None,:].repeat(W,1)/255
c=c+stars(2600,5)*np.clip(1-y*2.2,0,1)[...,None]
n=noise(W,H,1600,170,7,31); cl=np.clip((n-.50)*5,0,1)*np.clip((y-.2)*4,0,1)*np.clip((.8-y)*8,0,1)
base=np.stack([np.interp(y[:,0],[0,.5,.68,.8],[v[k] for v in ((14,24,58),(38,50,96),(168,92,100),(255,150,96))]) for k in range(3)],-1)[:,None,:]/255
c=c*(1-.75*cl[...,None])+base*.75*cl[...,None]
save(c,'sky_night')
# ── 달에서 본 하늘
c=np.zeros((H,W,3),np.float32)+np.array([.004,.005,.010])
c+=stars(9000,8)
u=(x-.1)*.55+(y-.95)*.9; band=np.exp(-(u/.13)**2); mw=noise(W,H,700,700,7,77); dust=np.clip((noise(W,H,420,420,6,5)-.46)*5,0,1)
c+=(band*np.clip(mw-.28,0,1)*(1-.75*dust))[...,None]*np.array([.36,.34,.42])*.8
# 지구
import sys
ex,ey,er=.66*W,.27*H,430
X=(np.arange(W)[None,:]-ex)/er; Y=(np.arange(H)[:,None]-ey)/er; r=np.sqrt(X**2+Y**2); inside=r<1
Z=np.sqrt(np.clip(1-r**2,0,1))
# 구면 좌표로 무늬를 입혀 가장자리에서 눌린다
t=.41; Yr=Y*np.cos(t)-X*np.sin(t); Xr=X*np.cos(t)+Y*np.sin(t)
lon=np.arctan2(Xr,Z)/np.pi+.5; lat=np.arcsin(np.clip(Yr,-1,1))/np.pi+.5
TW,TH=4096,2048
def tile(sx,sy,o,seed): return noise(TW,TH,sx,sy,o,seed)
land=tile(900,900,8,103); cl1=tile(760,300,8,55); cl2=tile(260,180,7,56); arid=tile(700,500,5,9)
yy=np.linspace(-1,1,TH)[:,None]
L=np.clip((land-.515)*26,0,1)
oce=np.array([.012,.075,.24])+np.clip((land-.44)*4,0,1)[...,None]*np.array([.0,.075,.10])
veg=np.array([.10,.22,.07]); sand=np.array([.52,.40,.22]); q=np.clip((arid-.47)*7+.5-np.abs(yy)*.9,0,1)[...,None]
gr=(veg*(1-q)+sand*q)*(0.75+.6*np.clip((tile(120,120,5,4)-.3),0,1))[...,None]
ice=np.clip((np.abs(yy)+(land-.5)*.5-.80)*12,0,1)[...,None]
T=oce*(1-L[...,None])+gr*L[...,None]; T=T*(1-ice)+np.array([.86,.9,.95])*ice
swirl=cl1*.62+cl2*.38; C=np.clip((swirl-.505+.05*np.cos(yy*9))*8,0,1)**.8
ui=np.clip((lon*TW*.5+900).astype(int),0,TW-1); vi=np.clip((lat*TH).astype(int),0,TH-1)
sun=np.array([-.62,-.18,.76]); sun/=np.linalg.norm(sun)
lit=X*sun[0]+Y*sun[1]+Z*sun[2]; day=np.clip(lit*1.25+.05,0,1)**.85
col=T[vi,ui]; cc=C[vi,ui][...,None]; shade=np.roll(C,(-7,-9),(0,1))[vi,ui][...,None]
col=col*(1-.35*shade); col=col*(1-cc*.95)+np.array([.97,.98,1.0])*cc*.95
h=np.array([sun[0],sun[1],sun[2]+1]); h/=np.linalg.norm(h); spec=np.clip(X*h[0]+Y*h[1]+Z*h[2],0,1)**70*(1-L[vi,ui])*(1-cc[...,0])
earth=col*day[...,None]*1.32+spec[...,None]*np.array([1,.93,.8])*.6*day[...,None]
fres=(1-Z)**2.4; earth+=fres[...,None]*np.array([.30,.58,1.0])*1.25*np.clip(lit+.35,0,1)[...,None]
m=np.clip((1-r)*er/1.6,0,1)[...,None]
c=c*(1-m)+earth*m
halo=np.exp(-np.clip(r-1,0,None)*17)*(r>=.995)*np.clip((X*sun[0]+Y*sun[1])/np.maximum(r,.01)+.75,0,1.6)
c+=halo[...,None]*np.array([.22,.46,.95])*.62
save(c,'sky_moon')
