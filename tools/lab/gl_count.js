// 그리기 명령별 부른 횟수와 보낸 바이트를 1초마다 적는다
(()=>{const P=WebGL2RenderingContext.prototype,C={},B={};
for(const k of Object.getOwnPropertyNames(P)){let d=Object.getOwnPropertyDescriptor(P,k);if(!d||typeof d.value!=='function')continue;const o=d.value;
P[k]=function(...a){C[k]=(C[k]||0)+1;if(/^(buffer|tex|compressed|uniform|getBuffer)/.test(k)){let n=0;for(const x of a)if(x&&x.byteLength){n=x.byteLength;const i=a.indexOf(x);if(/^buffer(Sub)?Data$/.test(k)&&typeof a[a.length-1]==='number'&&a.length>=5)n=a[a.length-1]*(x.BYTES_PER_ELEMENT||1);B[k+'(view'+(x.byteLength/1e6|0)+'MB)']=(B[k+'(view'+(x.byteLength/1e6|0)+'MB)']||0)+1}B[k]=(B[k]||0)+n}return o.apply(this,a)}}
setInterval(()=>{const f=o=>Object.entries(o).sort((a,b)=>b[1]-a[1]).slice(0,16).map(e=>e[0]+'='+e[1]).join(' ');console.log('GL '+f(C));console.log('BY '+f(B));for(const k in C)delete C[k];for(const k in B)delete B[k]},3000)})();
