// Repack the local 10.1.0.50000 BGRA atlas members without scaling.
// Run from the addon root with node tests/player_art.js [--write].
const fs = require('fs'), assert = require('assert')
const root = '../../../_references/dragonflight_ui/'
const members = new Map(fs.readFileSync(root+'db2_csv/UiTextureAtlasMember.csv','utf8').split(/\r?\n/).map(line=>{
    const [name,id,...fields]=line.split(',')
    return [+id,fields.map(Number)]
}))
function pack(name,source,atlas,w,h,items) {
    const blp=fs.readFileSync(root+'_wtl_extract/interface/hud/'+source+'.blp')
    assert.equal(blp.toString('ascii',0,4),'BLP2')
    assert.equal(blp[8],3)
    const pitch=blp.readUInt32LE(12)*4, start=blp.readUInt32LE(20)
    const tga=Buffer.alloc(18+w*h*4)
    tga[2]=2; tga.writeUInt16LE(w,12); tga.writeUInt16LE(h,14); tga[16]=32; tga[17]=8
    for(const [id,x,y,width,height] of items){
        const [group,left,right,top,bottom]=members.get(id)
        assert.deepEqual([group,right-left,bottom-top],[atlas,width,height])
        assert(x+width<=w && y+height<=h)
        for(let row=0;row<height;row++){
            const offset=start+pitch*(top+row)+4*left
            assert.equal(blp.copy(tga,18+4*((h-y-row-1)*w+x),offset,offset+4*width),4*width)
        }
    }
    const path='media/tex/unitframes/'+name+'.tga'
    if(process.argv.includes('--write'))fs.writeFileSync(path,tga)
    assert(fs.readFileSync(path).equals(tga),path)
    console.log('PASS',path)
}
pack('PlayerStates','uiunitframe',2060,512,128,[
    [16763,2,2,196,71], [16931,202,2,192,71], [16761,400,2,23,23], [16779,430,2,16,16],
    [16788,2,78,28,41], [16790,34,78,44,44], [16789,82,78,28,44]
])
pack('PlayerRest','uiunitframerestingflipbook',2075,512,64,[[16568,0,0,512,64]])
// The status tint carries its own lower-right corner alpha (same shape as mask 16897).
pack('UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Status','uiunitframe',2060,128,16,[[18402,2,3,124,10]])
