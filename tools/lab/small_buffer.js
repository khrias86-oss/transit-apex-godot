(()=>{const P=WebGL2RenderingContext.prototype;const a=P.bufferSubData,b=P.bufferData;
P.bufferSubData=function(t,f,d,s,n){return n===undefined?a.call(this,t,f,d):a.call(this,t,f,d.slice(s,s+n))};
P.bufferData=function(t,d,u,s,n){return n===undefined?b.call(this,t,d,u):b.call(this,t,d.slice(s,s+n),u)};
})();
