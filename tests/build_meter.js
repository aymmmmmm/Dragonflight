// Original meter chrome. Render at logical UI coordinates, supersample into
// standalone power-of-two BGRA textures for the 1.12 renderer.
const fs = require("fs"), path = require("path");
const dir = path.resolve(__dirname, "../media/tex/meter");
fs.mkdirSync(dir, {recursive:true});
const {min,max,abs,round,hypot,atan2,cos,pow}=Math;
const clamp=x=>min(1,max(0,x));
const blend=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*clamp(t));
const black=[0,0,0], gold=[255,205,13], brass=[152,110,41];
function texture(name,w,h,W,H,paint){
    const bytes=Buffer.alloc(18+w*h*4);
    bytes[2]=2; bytes.writeUInt16LE(w,12); bytes.writeUInt16LE(h,14);
    bytes[16]=32; bytes[17]=40;
    for(let j=0,p=18;j<h;j++) for(let i=0;i<w;i++,p+=4){
        let r=0,g=0,b=0,a=0;
        for(let u=0;u<4;u++) for(let v=0;v<4;v++){
            const c=paint((i+(u+.5)/4)*W/w,(j+(v+.5)/4)*H/h);
            if(!c)continue;
            const opacity=c[3]===undefined?1:clamp(c[3]);
            r+=c[0]*opacity;g+=c[1]*opacity;b+=c[2]*opacity;a+=opacity;
        }
        if(a){bytes[p]=round(b/a);bytes[p+1]=round(g/a);bytes[p+2]=round(r/a);bytes[p+3]=round(255*a/16);}
    }
    fs.writeFileSync(path.join(dir,name+".tga"),bytes);
}
function bevel(x,y,w,h,k){
    const l=min(x,w-x), t=min(y,h-y);
    return min(l,t,(l+t-k)*.7071);
}
texture("header",512,64,340,32,(x,y)=>{
    const d=bevel(x,y,340,32,4), gleam=pow(clamp(1-abs(x-172)/172),.7);
    if(d<0) return;
    if(d<.85) return [...blend([66,47,19],[220,164,58],gleam),.97];
    if(d<1.8) return black;
    const f=clamp((y-7)/23);
    return [...blend([7,6,8],[52,40,24],f*f),.96];
});
texture("rail",512,32,300,24,(x,y)=>{
    const d=bevel(x,y,300,24,1.7);
    if(d<0)return;
    if(d<.8)return [81,72,67,.88];
    if(d<2)return [0,0,0,.98];
    return [0,0,0,.86];
});
texture("fill",256,32,220,22,(x,y)=>{
    const d=min(y,22-y,x,220-x);
    const v=(.54+.46*x/220)*(.62+.38*clamp(d/1.55));
    const n=255*v;
    return [n,n,n];
});
texture("grip",32,32,16,16,(x,y)=>{
    if (min(x,y)<1||max(x,y)>14)return;
    const n=x+y;
    if ((n>=16&&n<18)||(n>=21&&n<23))return [22,16,8,.97];
    if ((n>=18&&n<19)||(n>=23&&n<24))return [245,218,165,.81];
});
for(const name of ["arrow","gear","socket","minus","plus","close"]){
    texture(name,64,64,22,22,(x,y)=>{
        const red=["minus","plus","close"].includes(name);
        const d=bevel(x,y,22,22,red?5:3.8);
        if(d<0)return;
        if(d<.88)return [0,0,0,.98];
        if(d<1.85)return blend([234,203,141],[103,82,54],y/22);
        if(d<2.75)return black;
        const dx=x-11,dy=y-11,r=hypot(dx,dy);
        let bg=red?blend([74,0,2],[182,20,8],y/22):blend([48,43,42],[14,12,10],y/22);
        if(d<3.42)bg=blend(bg,[254,212,146],.31);
        let a=-10;
        if(name==="gear") a=min(6+clamp(2*cos(8*atan2(dy,dx))+.47)*1.35-r,r-4.02);
        if(name==="arrow") a=min(15.7-y,y-7,((15.7-y)*.74-abs(dx))*.82);
        if(name==="plus"||name==="minus")a=min(5.7-abs(dx),1.28-abs(dy-(name==="minus"?3:0)));
        if(name==="plus")a=max(a,min(5.7-abs(dy),1.28-abs(dx)));
        if(name==="close")a=min(1.7-abs(abs(dx)-abs(dy)),5.4-max(abs(dx),abs(dy)));
        if(a>0)return blend([255,244,125],gold,(y-5)/9);
        return a>-.88?black:bg;
    });
}
for(const selected of [true,false]){
    texture(selected?"selected":"radio",32,32,14,14,(x,y)=>{
        const d=hypot(x-7,y-7);
        if(d>6.7)return;
        if(d>5.7)return blend([194,169,122],brass,y/14);
        if(d>3.65||!selected)return [10,8,4];
        return blend([255,251,116],[249,168,0],y/12);
    });
}
texture("next",16,32,9,13,(x,y)=>{
    if(x>=.7 && x<=8-abs(y-6.5)*1.18)return [237,221,182];
});
texture("hover",64,64,22,22,(x,y)=>{
    const d=bevel(x,y,22,22,3.8);
    if(d>0)return [255,208,89,.12+.58*clamp(1-abs(d-1.5)/1.5)];
});
