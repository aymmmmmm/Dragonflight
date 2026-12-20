// node tests/build_party_art.js [--check] from the addon root. Dragonflight 10.1.0.50000.
// Vanilla has no mask textures. Bake the two masks into POT fills before packaging.
const fs=require("fs"), path=require("path"), assert=require("assert");
const {execFileSync}=require("child_process");
const root=path.resolve(__dirname,"../../../..");
const ref=path.join(root,"_references/dragonflight_ui");
const out=path.resolve(__dirname,"../media/tex/unitframes/party");
const check=process.argv.includes("--check");
const rows=new Map(fs.readFileSync(path.join(ref,"db2_csv/UiTextureAtlasMember.csv"),"utf8")
    .split(/\r?\n/).map(line=>{const [name,...fields]=line.split(",");return [name,fields.map(Number)]}));
const tmp=fs.mkdtempSync(path.join(require("os").tmpdir(),"dfui-party-art-"));
console.log("ISOLATED",tmp);
const work=path.join(tmp,"sheet.tga");
function read(file,w,h) {
    execFileSync(path.join(root,"_tools/blp_to_tga.exe"),[path.join(ref,"_wtl_extract/interface",file+".blp"),work]);
    const data=fs.readFileSync(work);
    assert(data[2]===2 && data[16]===32 && data[17]===40);
    assert(data.readUInt16LE(12)===w && data.readUInt16LE(14)===h && data.length===18+w*h*4);
    return data.subarray(18);
}
function write(file,w,h,pixels) {
    const header=Buffer.alloc(18);
    header[2]=2;header[16]=32;header[17]=40;
    header.writeUInt16LE(w,12);header.writeUInt16LE(h,14);
    const data=Buffer.concat([header,pixels]);
    const dst=path.join(out,file+".tga");
    if(check) assert(fs.readFileSync(dst).equals(data),file);
    else fs.writeFileSync(dst,data);
}
function region(name,id,w,h) {
    const [,sheet,x,r,y,b]=rows.get("ui-hud-unitframe-"+name);
    assert(sheet===id && r-x===w && b-y===h,name);
    return [x,y];
}
try {
    if(!check) fs.mkdirSync(out,{recursive:true});
    const party=read("hud/uipartyframe",256,256);
    const unit=read("hud/uiunitframe",1024,512);
    const prefix="party-portraiton";
    assert.deepStrictEqual(region(prefix,2087,120,49),[123,57]);
    assert.deepStrictEqual(region(prefix+"-status",2087,120,49),[1,116]);
    assert.deepStrictEqual(region(prefix+"-incombat",2087,114,47),[123,116]);
    write("frame",256,256,party);
    const icons=Buffer.alloc(128*64*4);
    for(const [key,x,w,h] of [["group-leadericon",1,16,16],["pvp-allianceicon",19,28,41],
        ["pvp-hordeicon",49,44,44],["pvp-ffaicon",95,28,44]]) {
        const [l,t]=region("player-"+key,2060,w,h);
        for(let i=0;i<h;i++) {
            const off=4*((t+i)*1024+l);
            unit.copy(icons,4*((1+i)*128+x),off,off+4*w);
        }
    }
    write("icons",128,64,icons);
    // The approved preview expands DXT3 5:6:5 channels by shifting.
    // The shared converter scales them to 255, changing the lightning icon.
    const bolt=fs.readFileSync(path.join(ref,"_wtl_extract/interface/characterframe/disconnect-icon.blp"));
    assert(bolt[8]===2 && bolt[9]===8 && bolt[10]===1 && bolt.readUInt32LE(12)===64 && bolt.readUInt32LE(16)===64);
    const disconnect=Buffer.alloc(64*64*4);
    const bgr=c=>[(c&31)<<3,((c>>5)&63)<<2,(c>>11)<<3];
    for(let n=0;n<256;n++) {
        const start=bolt.readUInt32LE(20)+16*n;
        const a=bgr(bolt.readUInt16LE(start+8)),b=bgr(bolt.readUInt16LE(start+10));
        const indices=bolt.readUInt32LE(start+12);
        for(let i=0;i<16;i++) {
            const dst=4*((4*(n>>4)+(i>>2))*64+4*(n%16)+i%4);
            const weight=[3,0,2,1][(indices>>>(2*i))&3];
            for(let c=0;c<3;c++) disconnect[dst+c]=Math.floor((weight*a[c]+(3-weight)*b[c])/3);
            disconnect[dst+3]=((bolt[start+(i>>1)]>>((i%2)*4))&15)*17;
        }
    }
    write("disconnect",64,64,disconnect);
    for(const type of ["health","mana","energy","rage","focus"]) {
        const hp=type==="health",w=hp?70:74,h=hp?10:7;
        const [l,t]=region(prefix+"-bar-"+type,2087,w,h);
        const mask=read("hud/uipartyframeportraiton"+(hp?"health":"mana")+"mask",128,16);
        const pixels=Buffer.alloc(128*16*4);
        // Keep the exact atlas pixels in the mask's own coordinate system.
        // Extend edge colours one texel for filtering at fractional UI scales.
        const dx=hp?29:27,dy=hp?3:4;
        for(let y=-1;y<=h;y++)for(let x=-1;x<=w;x++) {
            const u=Math.max(0,Math.min(w-1,x)),v=Math.max(0,Math.min(h-1,y));
            const src=4*((t+v)*256+l+u),dst=4*((dy+y)*128+dx+x);
            const m=4*((dy+v)*128+dx+u);
            party.copy(pixels,dst,src,src+3);
            pixels[dst+3]=Math.round(party[src+3]*mask[m+3]/255);
        }
        assert(pixels[4*(8*128+64)+3]>240);
        write(type,128,16,pixels);
        if(hp || type==="mana") {
            for(let i=0;i<pixels.length;i+=4)
                pixels[i]=pixels[i+1]=pixels[i+2]=Math.max(pixels[i],pixels[i+1],pixels[i+2]);
            write(hp?"health-tint":"power-tint",128,16,pixels);
        }
    }
    console.log(check?"PASS: party textures match 10.1 sources":"Built 10 party textures");
} finally {
    if(fs.existsSync(work))fs.unlinkSync(work);
    fs.rmdirSync(tmp);
    assert(!fs.existsSync(tmp));
    console.log("CLEAN",tmp);
}
