// Convert the local 71346 HUD sprites for the 1.12 renderer. Requires sharp at build time only.
// node tests/build_meter.js [--check]
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const sharp = require("sharp");
const source = path.resolve(__dirname, "../../../../_references/forever_ui/client_71346/sprites/shared");
const out = path.resolve(__dirname, "../media/tex/meter");
const files = new Map(fs.readdirSync(source).map(f => [Number(f.split("__")[1]?.split(".")[0]), f]));
const art = {
    header:34976, background:35134, rail:35048, edge:34975, fill:31420, bordered:31421,
    grip:35135, "grip-hover":35131, "grip-down":35137,
    arrow:29316, "arrow-hover":29312, "arrow-down":29314, "arrow-open":29313,
    gear:35215, "gear-hover":35211, "gear-down":35213, "gear-open":35212,
    socket:24979, "socket-hover":24981, "socket-down":24985, "socket-open":24984,
    minus:23588, "minus-down":23589, plus:23590, "plus-down":23591, hover:23594,
    close:16908, panel:25035, next:24991, radio:25039, selected:25039
};
const sprite = id => path.join(source, files.get(id));
const power = n => 2 ** Math.round(Math.log2(n));
async function convert(name, id) {
    let input = sharp(sprite(id));
    if (name === "selected") {
        const composite = await input.composite([{input:sprite(25037)}]).png().toBuffer();
        input = sharp(composite);
    }
    const meta = await input.metadata();
    const w = power(meta.width), h = power(meta.height);
    const rgba = await input.ensureAlpha().resize(w,h,{fit:"fill"}).raw().toBuffer();
    assert.strictEqual(rgba.length,4*w*h);
    const tga = Buffer.alloc(18+rgba.length);
    tga[2]=2; tga[16]=32; tga[17]=40;
    tga.writeUInt16LE(w,12); tga.writeUInt16LE(h,14);
    for(let i=0;i<rgba.length;i+=4){
        tga[i+18]=rgba[i+2]; tga[i+19]=rgba[i+1];
        tga[i+20]=rgba[i]; tga[i+21]=rgba[i+3];
    }
    const file=path.join(out,name+".tga");
    if(process.argv.includes("--check")) assert(tga.equals(fs.readFileSync(file)),name);
    else fs.writeFileSync(file,tga);
}
Promise.all(Object.entries(art).map(([key,id])=>convert(key,id)))
    .then(()=>console.log("PASS meter sprites:",Object.keys(art).length))
    .catch(e=>{console.error(e);process.exitCode=1;});
