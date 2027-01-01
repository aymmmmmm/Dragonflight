// Dragonflight 10.1.0.50000, CommonIcons. Copy both members at native
// resolution and use the project's BLP mip builder for small UI sizes.
// node tests/build_hud_stepper.js --check verifies the complete shipped file.
const fs = require('fs')
const path = require('path')
const assert = require('assert')
const {execFileSync} = require('child_process')
const root = path.resolve(__dirname, '../../../..')
const ref = path.join(root, '_references/dragonflight_ui')
const source = path.join(ref, '_wtl_extract/interface/common/commonicons.blp')
const name = 'hud-step-arrows'
const target = path.resolve(__dirname, '../media/tex/gui/settings', name+'.blp')
const members = fs.readFileSync(path.join(ref, 'db2_csv/UiTextureAtlasMember.csv'), 'utf8')
  .split(/\r?\n/).map(line=>line.split(','))
const hash = require('crypto').createHash('sha256').update(fs.readFileSync(source)).digest('hex')
assert.strictEqual(hash, '66011c1f92b22780ba67c3ee1891e2dbc18e964394f5d87a6d7a4a3097193e3c')
const dir = fs.mkdtempSync(path.join(require('os').tmpdir(), 'dfui-hud-arrows-'))
console.log('ISOLATED',dir)
const atlas = path.join(dir,'commonicons.tga')
const packed = path.join(dir,name+'.tga')
const output = path.join(dir,name+'.blp')
try {
  execFileSync(path.join(root,'_tools/blp_to_tga.exe'),[source,atlas])
  const src=fs.readFileSync(atlas)
  assert(src[2]===2 && src[16]===32 && src[17]===40)
  const width=src.readUInt16LE(12)
  const page=Buffer.alloc(18+512*256*4)
  src.copy(page,0,0,18)
  page.writeUInt16LE(512,12)
  page.writeUInt16LE(256,14)
  for (const [side,member,id] of [[0,'common-icon-backarrow',10062],[1,'common-icon-forwardarrow',10100]]) {
    const row=members.find(r=>r[0]===member && Number(r[1])===id)
    const [sheet,x,right,y,bottom]=row.slice(2,7).map(Number)
    assert(sheet===1563 && right-x===256 && bottom-y===256 && right<=width && bottom<=src.readUInt16LE(14))
    for(let j=0;j<256;j++) {
      const start=18+4*((y+j)*width+x)
      const dest=18+4*(j*512+side*256)
      assert.strictEqual(src.copy(page,dest,start,start+1024),1024)
    }
  }
  fs.writeFileSync(packed,page)
  execFileSync(process.execPath,[path.join(root,'_tools/tga_to_blp2_argb_mips.js'),'--verify',packed])
  const data=fs.readFileSync(output)
  assert(data.toString('ascii',0,4)==='BLP2' && data[8]===3 && data[11]===1)
  assert(data.readUInt32LE(12)===512 && data.readUInt32LE(16)===256)
  let offset=data.readUInt32LE(20)
  assert(data.subarray(offset,offset+512*256*4).equals(page.subarray(18)))
  for(let i=0;i<10;i++){
    const length=(512>>i)*Math.max(1,256>>i)*4
    assert(data.readUInt32LE(20+4*i)===offset && data.readUInt32LE(84+4*i)===length)
    offset+=length
  }
  assert.strictEqual(offset,data.length)
  if (process.argv.includes('--check')) assert(fs.readFileSync(target).equals(data),'stale HUD arrow texture')
  else fs.writeFileSync(target,data)
  console.log('PASS: both native 256x256 Dragonflight arrow members, all 10 mip levels')
} finally {
  for (const file of [atlas,packed,output]) if(fs.existsSync(file)) fs.unlinkSync(file)
  fs.rmdirSync(dir)
}
