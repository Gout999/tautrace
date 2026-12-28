import {readFileSync, writeFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
execFileSync('moon',['build','bridge','--target','js','--release'],{stdio:'inherit'})
const engine=readFileSync('_build/js/release/build/bridge/bridge.js','utf8')
const match=engine.match(/export\s*\{\s*(\S+)\s+as measure\s*\}/)
if(!match || /<\/script/i.test(engine)) throw Error('Unexpected JS export format')
const template=readFileSync('web/demo.html','utf8')
const output=template.replace('/*@@engine@@*/',()=>engine+'\nconst measure = '+match[1]+';')
writeFileSync('_build/TauTrace.html',output)
console.log('Open _build/TauTrace.html in your browser')
