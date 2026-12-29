// 큰 메모리 전체를 넘기지 않고 필요한 조각만 복사해서 넘긴다
(()=>{const P=WebGL2RenderingContext.prototype;
for(const [k,m] of [['uniform1fv',0],['uniform2fv',0],['uniform3fv',0],['uniform4fv',0],['uniform1iv',0],['uniform2iv',0],['uniform3iv',0],['uniform4iv',0],['uniform1uiv',0],['uniform2uiv',0],['uniform3uiv',0],['uniform4uiv',0],['uniformMatrix2fv',1],['uniformMatrix3fv',1],['uniformMatrix4fv',1]]){
const o=P[k];P[k]=m?function(l,t,d,s,n){return n===undefined?o.call(this,l,t,d):o.call(this,l,t,d.slice(s,s+n))}:function(l,d,s,n){return n===undefined?o.call(this,l,d):o.call(this,l,d.slice(s,s+n))}}
})();
