// node tests/personalresource_art.js [--write] from a project checkout.
// Copy original 10.1 texels. Only the power-of-two transparent margin is new.
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const { execFileSync } = require("child_process");
const addon = path.resolve(__dirname, "..");
const project = path.resolve(addon, "../../..");
const ref = path.join(project, "_references/dragonflight_ui");
const source = path.join(ref, "_wtl_extract/interface");
const dest = path.join(addon, "media/tex/unitframes/personal");
const csv = fs.readFileSync(path.join(ref, "db2_csv/UiTextureAtlasMember.csv"), "utf8").split(/\r?\n/);
const tmp = fs.mkdtempSync(path.join(project,"_tmp/resource-atlas-"));
console.log(tmp);
const files = [];
function decode(file) {
  const tga = path.join(tmp, path.basename(file)+".tga");
  files.push(tga);
  execFileSync(path.join(project, "_tools/blp_to_tga.exe"), [path.join(source,file),tga]);
  const b = fs.readFileSync(tga);
  assert(b[2]===2 && b[16]===32 && b[17]===40);
  return b;
}
function save(name,b) {
  const target = path.join(dest,name+".tga");
  if (process.argv.includes("--write")) {
    fs.mkdirSync(dest,{recursive:true});
    if (!fs.existsSync(target)) fs.writeFileSync(target,b,{flag:"wx"});
  }
  assert(fs.readFileSync(target).equals(b),name);
}
try {
  const fill=decode("targetingframe/ui-targetingframe-barfill.blp");
  assert(fill.readUInt16LE(12)===512 && fill.readUInt16LE(14)===64);
  save("barfill",fill);
  for (const cls of ["rogue","druid"]) {
    const b=decode("hud/ui"+cls+"combopoints2x.blp");
    const stride=b.readUInt16LE(12);
    const suffixes=cls==="rogue" ? ["bg-shadow","bg-dis","bg","icon-red"] : ["bg-shadow","bg-dis","bg-active","icon"];
    for (const [i,suffix] of suffixes.entries()) {
      const key="uf-"+cls+"cp-"+suffix+"-2x";
      const row=csv.find(s=>s.startsWith(key+","));
      const [atlas,x,right,y,bottom]=row.split(",").slice(2,7).map(Number);
      assert.strictEqual(atlas,cls==="rogue"?2301:2284);
      const w=right-x,h=bottom-y,n=i===3?32:64;
      assert(w<=n && h<=n && right<=stride && bottom<=b.readUInt16LE(14));
      const out=Buffer.alloc(18+4*n*n);
      b.copy(out,0,0,18);
      out.writeUInt16LE(n,12); out.writeUInt16LE(n,14);
      for(let r=0;r<h;r++) {
        const start=18+4*((y+r)*stride+x);
        b.copy(out,18+4*((Math.floor((n-h)/2)+r)*n+(n-w)/2),start,start+4*w);
      }
      save(cls+"-"+["shadow","empty","active","point"][i],out);
    }
  }
  console.log("PASS 9 original DF textures");
} finally {
  for(const file of files) if(fs.existsSync(file) && path.dirname(file)===tmp && fs.lstatSync(file).isFile()) fs.unlinkSync(file);
  fs.rmdirSync(tmp);
  console.log("removed", !fs.existsSync(tmp));
}
