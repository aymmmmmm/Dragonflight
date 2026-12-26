// Run from Dragonflight with Node. --verify is read-only.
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
function ramp(t,stops) {
  for(let i=1;i<stops.length;i++){
    const [a,...l]=stops[i-1], [z,...r]=stops[i]
    if (t<=z) {
      const u=Math.max(0,(t-a)/(z-a)), k=u*u*(3-2*u)
      return l.map((v,j)=>Math.round(v+(r[j]-v)*k))
    }
  }
  throw new Error('outside tile')
}
const blue=[[-16,50,94,213,69],[-4,50,94,213,69],[-1.6,74,139,238,115],
  [-.42,138,210,255,207],[.25,76,148,241,212],[1.03,29,57,132,112],[2.7,27,57,135,0],[16,27,57,135,0]]
const gold=[[-16,62,121,238,91],[-4.5,62,121,238,91],[-2,115,183,255,145],
  [-.68,255,241,168,246],[.24,255,208,92,248],[1.05,173,100,23,144],[3.4,248,168,41,0],[16,248,168,41,0]]
// First and last sample centers are the exact common edges. Extrude one texel
// on each side, so a fractional UI scale never samples another mask.
const samples=Array.from({length:16},(_,i)=>basis(Math.max(0,Math.min(13,i-1))/13))
function offset(m,x,y) {
  return 18+4*((m>>5)*16*w+(m&31)*16+y*w+x)
}
for(let m=0;m<512;m++) for(let y=0;y<16;y++) for(let x=0;x<16;x++){
  const d=distance(m,samples[x],samples[y])
  for(const selected of [0,1]){
    const [r,g,bl,a]=ramp(d,selected?gold:blue)
    b.set([bl,g,r,a],offset(m+512*selected,x,y))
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
    assert(alpha<=(state ? 6 : 0))
  }
}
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
  execFileSync(path.join(root,'_tools/blp_to_tga.exe'),[source,path.join(media,'quest-poi.tga')])
  fs.writeFileSync(target,b)
}
console.log('PASS: 1024 smooth tiles, all shared edges identical')
