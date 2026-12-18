// Rebuild with Node from the 10.1 extraction, or verify committed media with --check.
const fs = require("fs");
const path = require("path");
const os = require("os");
const {execFileSync} = require("child_process");
const assert = require("assert");
const addon = path.resolve(__dirname, "..");
const root = path.resolve(addon, "../../..");
const refs = path.join(root, "_references/dragonflight_ui");
const out = path.join(addon, "media/tex/panels/df/professions/recipe");
const check = process.argv.includes("--check");
const rects = new Map();
for (const row of fs.readFileSync(path.join(refs,"db2_csv/UiTextureAtlasMember.csv"), "utf8").split(/\r?\n/)) {
    const [name,,id,l,r,t,b] = row.split(",");
    rects.set(name.toLowerCase(), {id:+id,x:+l,y:+t,w:r-l,h:b-t});
}
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "dfui-professions-"));
const file = path.join(tmp,"source.tga");
let count = 0;
function decode(name) {
    execFileSync(path.join(root,"_tools/blp_to_tga.exe"),
        [path.join(refs,"_wtl_extract/interface",name+".blp"),file]);
    const buf = fs.readFileSync(file);
    const w = buf.readUInt16LE(12), h = buf.readUInt16LE(14);
    assert(buf[2]===2 && buf[16]===32 && buf[17]===40 && buf.length===18+w*h*4, name);
    return {buf,w,h};
}
function blank(w,h) {
    const buf=Buffer.alloc(18+w*h*4);
    buf[2]=2;
    buf.writeUInt16LE(w,12);
    buf.writeUInt16LE(h,14);
    buf[16]=32;
    buf[17]=40;
    return {buf,w,h};
}
function save(name,im) {
    const target=path.join(out,name+".tga");
    assert(!(im.w & (im.w-1)) && !(im.h & (im.h-1)) && im.buf.some((v,i)=>i>=18 && i%4===1 && v),name);
    if (check) assert(fs.readFileSync(target).equals(im.buf), name);
    else fs.writeFileSync(target,im.buf);
    count++;
}
// Resample within a single atlas member. Clamp both taps to avoid pulling in adjacent frames.
function copy(src, rect, dest, dx=0, dy=0, w=dest.w, h=dest.h) {
    const {x,y,w:sw,h:sh}=rect;
    assert(x>=0 && y>=0 && x+sw<=src.w && y+sh<=src.h && dx+w<=dest.w && dy+h<=dest.h);
    for(let j=0;j<h;j++){
        const v=Math.max(0,(j+.5)*sh/h-.5);
        const y0=Math.floor(v),fy=v-y0;
        const stride=y0+1<sh?src.w*4:0;
        for(let i=0;i<w;i++){
            const u=Math.max(0,(i+.5)*sw/w-.5);
            const x0=Math.floor(u),fx=u-x0;
            const next=x0+1<sw?4:0;
            const a=18+4*((y+y0)*src.w+x+x0), b=a+stride;
            const to=18+4*((dy+j)*dest.w+dx+i);
            for(let k=0;k<4;k++){
                const top=src.buf[a+k]*(1-fx)+src.buf[a+k+next]*fx;
                const bottom=src.buf[b+k]*(1-fx)+src.buf[b+k+next]*fx;
                dest.buf[to+k]=Math.round(top*(1-fy)+bottom*fy);
            }
        }
    }
}
function exportRect(src,key,name,w,h) {
    const rect=rects.get(key);
    assert(rect,key);
    const image=blank(w,h);
    copy(src,rect,image);
    save(name,image);
}
try {
    if(!check) fs.mkdirSync(out,{recursive:true});
    const prof=decode("professions/professions");
    const auction=decode("auctionframe/auctionhouse");
    for(const color of ["white","green","blue","purple","orange"])
        exportRect(auction,"auctionhouse-itemicon-border-"+color,"output-"+color,128,128);
    exportRect(auction,"auctionhouse-icon-favorite","favorite",32,32);
    for(const key of ["high","medium","low"]) {
        const skill=blank(16,16);
        copy(prof,rects.get("professions-icon-skill-"+key),skill,1,0,13,15);
        save("skill-"+key,skill);
    }
    for(const key of ["expand","collapse"])
        exportRect(prof,"professions-recipe-header-"+key,key,32,16);
    for(const key of ["active","hover"])
        exportRect(prof,"professions_recipe_"+key,"row-"+key,256,32);
    for(const key of ["bg","frame"])
        exportRect(prof,"professions-skillbar-"+key,"rank-"+key,512,32);
    for(const state of ["up","down","check","highlight","check-disabled"])
        save("checkbox-"+state,decode("buttons/ui-checkbox-"+state));
    const rock=decode("framegeneral/ui-background-rock");
    const stone=blank(512,512);
    copy(rock,{x:0,y:0,w:rock.w,h:rock.h},stone);
    save("rock",stone);
    exportRect(prof,"skillbar_fill_flipbook_defaultblue","rank-default",512,32);
    // Retail flipbooks have 2 columns, 34px rows and a 2s period. Keep the same
    // duration at 12fps in a single 512-square sheet per profession. One texel
    // of duplicated padding above and below each frame prevents linear bleed.
    for(const [key,rect] of rects){
        if(!key.startsWith("skillbar_flare_")) continue;
        const kit=key.slice("skillbar_flare_".length);
        const fill=rects.get("skillbar_fill_flipbook_"+kit);
        assert(fill && fill.id===rect.id && fill.w===1712 && !(fill.h%34),kit);
        const fx=decode("professions/professionsfx"+kit);
        const sheet=blank(512,512);
        for(let j=0;j<24;j++){
            const frame=Math.floor(j*2*fill.h/34/24);
            const source={x:fill.x+(frame%2)*856,y:fill.y+Math.floor(frame/2)*34,w:856,h:34};
            const y=1+20*j;
            copy(fx,source,sheet,0,y,512,18);
            const start=18+y*2048;
            sheet.buf.copyWithin(start-2048,start,start+2048);
            sheet.buf.copyWithin(start+18*2048,start+17*2048,start+18*2048);
        }
        copy(fx,rect,sheet,0,484,64,24);
        // Jewelcrafting holds the same image across several frames in the source.
        // Check visibility and padding separately from the presence of animation.
        let animated=false;
        const stride=sheet.w*4;
        const rows=(y,n)=>sheet.buf.subarray(18+y*stride,18+(y+n)*stride);
        for(let j=0;j<24;j++){
            const y=1+20*j;
            const pixels=rows(y,18);
            assert(pixels.some((v,k)=>k%4===3 && v),kit+" empty frame "+j);
            assert(rows(y-1,1).equals(rows(y,1)) && rows(y+18,1).equals(rows(y+17,1)),kit+" padding "+j);
            if(!pixels.equals(rows(1,18))) animated=true;
        }
        assert(animated,kit+" has no animation");
        save("rank-"+kit,sheet);
    }
    assert.strictEqual(count,35);
    console.log(check?"Verified":"Built",count,"Dragonflight profession textures");
} finally {
    if(fs.existsSync(file)) fs.unlinkSync(file);
    fs.rmdirSync(tmp);
}
