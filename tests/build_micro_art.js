// node tests/build_micro_art.js [--check] from the addon root.
// Local client 71346: PvP class symbols (137221) and the common micro-button (4708813).
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const {execFileSync} = require("child_process");
const root = path.resolve(__dirname, "../../../..");
const src = path.join(root, "_references/forever_ui/client_71346/raw/interface");
const out = path.resolve(__dirname, "../media/tex/micromenu/player-classes.tga");
const temp = fs.mkdtempSync(path.join(require("os").tmpdir(),"dfui-class-"));
function decode(name,width,height) {
    const tga=path.join(temp,"sheet.tga");
    execFileSync(path.join(root,"_tools/blp_to_tga.exe"),[path.join(src,name+".blp"),tga]);
    const b=fs.readFileSync(tga);
    assert(b[2]===2 && b[16]===32 && b[17]===40);
    assert(b.readUInt16LE(12)===width && b.readUInt16LE(14)===height);
    return b.subarray(18);
}
const W=51,H=70; // Same visible area as color_micro, rendered at 20 x 30.
const atlas=Buffer.alloc(18+512*512*4);
atlas[2]=2; atlas[16]=32; atlas[17]=40;
atlas.writeUInt16LE(512,12); atlas.writeUInt16LE(512,14);

// Area sample in premultiplied BGRA so transparent pixels never leave a dark fringe.
function symbol(sheet,col) {
    const edges=[0,64,127,190,253], left=edges[col%4], right=edges[col%4+1];
    const top=Math.floor(col/4)*64;
    const pixels=[];
    for(let y=0;y<H;y++) for(let x=0;x<W;x++) {
        const v=[0,0,0,0];
        for(let j=0;j<4;j++) for(let i=0;i<4;i++) {
            const u=((x+(i+.5)/4)/W-.5)*20/18+.5;
            const t=((y+(j+.5)/4)/H-.5)*30/18+.5;
            if(u<0 || u>=1 || t<0 || t>=1) continue;
            const p=4*(256*(top+Math.floor(64*t))+left+Math.floor(u*(right-left)));
            const a=sheet[p+3]/(255*16);
            for(let c=0;c<3;c++) v[c]+=a*sheet[p+c];
            v[3]+=a;
        }
        if(v[3]) for(let c=0;c<3;c++) v[c]/=v[3];
        pixels.push(v);
    }
    return pixels;
}
function build(col,icons,hud) {
    for(let y=0;y<H;y++) for(let x=0;x<W;x++) {
        const [b,g,r,a]=icons[y*W+x];
        const mono=.299*r+.587*g+.114*b;
        // ButtonBG-Down-2x, visible bounds [10,61) x [10,80) in the 64 x 82 region.
        const base=hud[4*((169+10+y)*1024+67+10+x)+3]/255;
        let shade=0;
        for(let j=y-4;j<=y;j++) for(let i=x-2;i<=x+2;i++)
            if(i>=0 && i<W && j>=0) shade+=icons[j*W+i][3]*.6/25;
        const alpha=a+(1-a)*(base+shade*(1-base));
        for(let row=0;row<6;row++) {
            const state=row%3, p=18+4*((row*80+5+y)*512+col*56+2+x);
            const rgb=row<3?[b,g,r]:[mono,mono,mono];
            // Highlight uses the button's ADD pass. It lights the symbol alone.
            const gain = state===2 ? .38 : state===1 ? .52 : 1;
            for(let c=0;c<3;c++) {
                const color=state===2?rgb[c]*.60+[60,170,240][c]*.40:rgb[c];
                atlas[p+c]=Math.round(color*gain*(state===2?1:alpha?a/alpha:0));
            }
            atlas[p+3]=Math.round(255*(state===2?a:alpha));
        }
    }
}
try {
    const glyphs=decode("worldstateframe/icons-classes",256,256);
    const hud=decode("hud/uimicromenu2x",1024,512);
    for(let col=0;col<9;col++) build(col,symbol(glyphs,col),hud);
    if(process.argv.includes("--check")) assert(fs.readFileSync(out).equals(atlas),out);
    else fs.writeFileSync(out,atlas);
    console.log("PASS micro artwork: 9 classes, 2 palettes, 3 button states");
} finally {
    fs.rmSync(temp,{recursive:true,force:true});
}
