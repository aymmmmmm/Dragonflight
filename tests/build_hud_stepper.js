// node tests/build_hud_stepper.js [--check] from the addon root.
// One analytic chevron. Mirror U for the right button. The distance ramps
// use HUD units so the edge is still antialiased when sampled without mipmaps.
const fs = require("fs");
const assert = require("assert");
const path = require("path");
const file = path.join(__dirname, "../media/tex/gui/settings/hud-chevron.tga");
const side = 128;
const bytes = Buffer.alloc(18 + side*side*4);
bytes[2] = 2;
bytes.writeUInt16LE(side,12);
bytes.writeUInt16LE(side,14);
bytes[16] = 32;
bytes[17] = 40;

const clamp = x => Math.min(1, Math.max(0,x));
function smooth(x) {
    const t=clamp(x);
    return t*t*(3-2*t);
}
function distance(x,y) {
    // Two 45-degree strokes with a continuous rounded join and round caps.
    x-=6.45;
    y=Math.abs(y-10);
    const t=Math.min(7.1, Math.max(0,(x+y)*.5));
    return Math.hypot(x-t,y-t);
}
for (let j=0;j<side;j++) for (let i=0;i<side;i++) {
    const x=(i+.5)*20/side, y=(j+.5)*20/side;
    const d=distance(x,y);
    const face=smooth((1.99-d)/1.06);
    const shade=.85*smooth((2.8-distance(x,y-.55))/1.3);
    const alpha=face+shade*(1-face);
    const relief=distance(x,y+.42)-distance(x,y-.42);
    const value=224-3.5*(y-3)+29*relief;
    const k=18+4*(i+j*side);
    for (let ch=0;ch<3;ch++) {
        const color=Math.min(255,value+[-19,-5,6][ch]);
        bytes[k+ch]=Math.round(alpha ? (face*color+10*shade*(1-face))/alpha : 10);
    }
    bytes[k+3]=Math.round(255*alpha);
}
if (process.argv.includes("--check")) assert.deepStrictEqual(fs.readFileSync(file),bytes);
else fs.writeFileSync(file,bytes);
