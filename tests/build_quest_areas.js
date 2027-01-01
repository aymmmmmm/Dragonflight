// --verify never writes addon files. --areas-only skips the independent badge.
// Each square samples a 3x3 occupancy mask in row-major order, low bit at top left.
// At tile boundaries both the quadratic B-spline field and its derivative agree.
const fs = require('fs')
const path = require('path')
const assert = require('assert')
const {execFileSync} = require('child_process')
const root = path.resolve(__dirname, '../../../..')
const media = path.resolve(__dirname, '../media/map')
const source = path.join(root,'_references/dragonflight_ui/_wtl_extract/interface/questframe/questcampaignmapicons.blp')
const verify = process.argv.includes('--verify')
const w=512, b=Buffer.alloc(18+w*w*4)
b[2]=2
b.writeUInt16LE(w,12)
b.writeUInt16LE(w,14)
b[16]=32
b[17]=40

function basis(t) {
  const a=1-t
  return {v:[.5*a*a,.5+a*t,.5*t*t],d:[-a,a-t,t]}
}
// Distance in map units, approximated using the slope of the field.
// Lower-bounding the slope prevents a halo at saddle points.
function distance(m,x,y) {
  let f=0,dx=0,dy=0
  for(let j=0;j<3;j++) for(let i=0;i<3;i++){
    if(m & (1<<(j*3+i))){
      f+=x.v[i]*y.v[j]
      dx+=x.d[i]*y.v[j]
      dy+=x.v[i]*y.d[j]
    }
  }
  return (.46-f)*10.4375/Math.max(.55,Math.hypot(dx,dy))
}
// QuestBlobDataProvider.lua specifies Inside/Outside with alpha 128/192.
// 1.12 has no QuestPOIFrame: only the coverage and UV mapping are local.
function stockBlobs() {
  const manifest=fs.readFileSync(path.join(root,'_tools/wow.tools.local/manifests/10.1.0.50000.wtlm'))
  const keys=new Map()
  for(let i=24;i<manifest.length;i+=20){
    const id=manifest.readUInt32LE(i)
    if(id===334387 || id===334388 || id===342531) keys.set(id,manifest.subarray(i+4,i+20))
  }
  const dir=fs.mkdtempSync(path.join(require('os').tmpdir(),'dfui-questblob-'))
  const file=path.join(dir,'source.tga')
  console.log('ISOLATED',dir)
  function read(id,suffix,size) {
    const src=['dragonflight_ui/_wtl_extract','forever_ui/client_71346/raw']
      .map(tree=>path.join(root,'_references',tree,'interface/worldmap/ui-questblob-'+suffix+'.blp'))
      .find(p=>fs.existsSync(p) && require('crypto').createHash('md5').update(fs.readFileSync(p)).digest().equals(keys.get(id)))
    assert(src,'Missing build 50000 QuestBlob '+id)
    execFileSync(path.join(root,'_tools/blp_to_tga.exe'),[src,file])
    const t=fs.readFileSync(file)
    assert(t[2]===2 && t[16]===32 && t[17]===40 && t.readUInt16LE(12)===size && t.readUInt16LE(14)===size)
    // Both border strips repeat horizontally. Keep one BGRA column.
    const column=[]
    for(let y=0;y<size;y++){
      const start=18+4*y*size
      for(let x=1;x<size;x++) assert.strictEqual(t.readUInt32LE(start),t.readUInt32LE(start+x*4))
      column.push(Array.from(t.subarray(start,start+4)))
    }
    return column
  }
  try {
    const fill=read(334387,'inside',64)
    for(const pixel of fill) assert.deepStrictEqual(pixel,fill[0])
    const normal=read(334388,'outside',16)
    const selected=read(342531,'outside-white',16)
    assert.deepStrictEqual(normal.map(p=>p[3]),selected.map(p=>p[3]))
    // The 10.1 provider specifies no gold texture. Keep the DFUI selection
    // cue by tinting the white strip with Typography.selected (RGB 1, .82, .24).
    for(const p of selected){p[0]=Math.round(p[0]*.24);p[1]=Math.round(p[1]*.82)}
    return {inside:fill[0],outside:[normal,selected]}
  } finally {
    if(fs.existsSync(file)) fs.unlinkSync(file)
    fs.rmdirSync(dir)
  }
}
const {inside,outside}=stockBlobs()
// Sample the strip across four map units. Blend the two premultiplied
// samples across one map unit at the contour to avoid a jagged seam.
function blob(d,strip) {
  const coverage=Math.max(0,Math.min(1,.5-d))
  const v=Math.max(0,Math.min(15,(d-.5)*4))
  const i=Math.floor(v),lo=strip[i],hi=strip[Math.min(i+1,15)]
  const a=coverage*inside[3]*128/255
  const b=(1-coverage)*(1-(v-i))*lo[3]*192/255
  const c=(1-coverage)*(v-i)*hi[3]*192/255
  const alpha=a+b+c
  const channel=k=>alpha?Math.round((inside[k]*a+lo[k]*b+hi[k]*c)/alpha):lo[k]
  return [channel(0),channel(1),channel(2),Math.round(alpha)]
}
// First and last sample centers are the exact common edges. Extrude one texel
// on each side, so a fractional UI scale never samples another mask.
const samples=Array.from({length:16},(_,i)=>basis(Math.max(0,Math.min(13,i-1))/13))
function offset(m,x,y) {
  return 18+4*((m>>5)*16*w+(m&31)*16+y*w+x)
}
for(let m=0;m<512;m++) for(let y=0;y<16;y++) for(let x=0;x<16;x++){
  const d=distance(m,samples[x],samples[y])
  for(const selected of [0,1]){
    b.set(blob(d,outside[selected]),offset(m+512*selected,x,y))
  }
}
// questareas.lua stretches straight edges and omits the outermost fringe.
// Check both states against the sampled pixels, excluding the extruded gutter.
for (const state of [0,512]) {
  for (const m of [1,4,64,256,7,56,63,448,504,511,73,146,219,292,438]) {
    let alpha=0
    for(let y=1;y<=14;y++) for(let x=1;x<=14;x++) {
      const pixel=(i,j)=>b.readUInt32LE(offset(state+m,i,j))
      if ([1,4,64,256].includes(m)) alpha+=pixel(x,y)>>>24
      else if ([73,146,219,292,438].includes(m)) assert.strictEqual(pixel(x,y),pixel(x,1))
      else assert.strictEqual(pixel(x,y),pixel(1,y))
    }
    assert.strictEqual(alpha,0)
  }
  const full=offset(state+511,7,7)
  assert.deepStrictEqual(Array.from(b.subarray(full,full+4)),[...inside.slice(0,3),128])
  assert.strictEqual(b[offset(state,7,7)+3],0)
}
assert(blob(.5,outside[0])[0]>blob(.5,outside[0])[2])
assert(blob(.5,outside[1])[2]>blob(.5,outside[1])[0])
// Adjacent masks share six bits. Every possible matching edge must be identical.
const edges=new Map()
function check(key,m,point){
  const line=[]
  for(let k=0;k<16;k++) line.push(b.readUInt32LE(offset(m,...point(k))))
  if(edges.has(key)) assert.deepStrictEqual(line,edges.get(key),key)
  else edges.set(key,line)
}
for(let m=0;m<1024;m++){
  const mode=m>>9
  check('h'+mode+':'+(m&219),m,k=>[1,k])
  check('h'+mode+':'+((m>>1)&219),m,k=>[14,k])
  check('v'+mode+':'+(m&63),m,k=>[k,1])
  check('v'+mode+':'+((m>>3)&63),m,k=>[k,14])
}
const target=path.join(media,'quest-areas.tga')
if(verify) {
  assert(fs.readFileSync(target).equals(b),'stale quest-areas.tga')
  const hash=file=>require('crypto').createHash('sha256').update(fs.readFileSync(file)).digest('hex')
  assert.strictEqual(hash(source),'4bffef8f957b398009c1bb633a48e8d9c1299efe9a57604f06cbfdfc9bf00f24')
  assert.strictEqual(hash(path.join(media,'quest-poi.tga')),'aebccd2179a36ca54065aca61cb2556bf60a52e54e767dbc8dc110057efc5b44')
} else {
  if(!process.argv.includes('--areas-only'))
    execFileSync(path.join(root,'_tools/blp_to_tga.exe'),[source,path.join(media,'quest-poi.tga')])
  fs.writeFileSync(target,b)
}
console.log('PASS: 1024 smooth tiles, all shared edges identical')
