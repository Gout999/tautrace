// Compare the actual JS export with a slow, independent enumerator that
// knows only the definitions of adjacent block means and their differences.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
const js = readFileSync('_build/js/release/build/bridge/bridge.js')
const {measure} = await import('data:text/javascript;base64,' + js.toString('base64'))
const run = (text, compact=false) => JSON.parse(measure(text, 0.5, compact))
const gap = readFileSync('examples/gap.csv','utf8')
assert.equal(run(gap).points[0].allan.value, 0)
assert.ok(Math.abs(run(gap,true).points[0].allan.value - Math.sqrt(1000)) < 1e-12)
assert.match(run('0,1\n0,2').error,/line 2/)
assert.ok(run('0,1').error)
assert.ok(JSON.parse(measure(gap,0,false)).error)
function oracle(xs,m,k) {
  let ss=0, terms=0
  for(let i=0;i+k*m<=xs.length;i++){
    const span = xs.slice(i,i+k*m)
    if(span.includes(null)) continue
    const means = Array.from({length:k},(_,b)=>
      span.slice(b*m,b*m+m).reduce((a,x)=>a+x,0)/m)
    const [a,b,c] = means
    const delta = k===2 ? b-a : c-2*b+a
    ss += delta*delta
    terms++
  }
  return terms ? {terms, value: Math.sqrt(ss/terms/(k===2?2:6))} : undefined
}
let checked=0, curves=0
for(let code=0; code<3**8; code++){
  const xs=Array.from({length:8},(_,i)=>[null,-1,2][Math.floor(code/3**i)%3])
  const data=xs.flatMap((x,i)=>x===null?[]:[i+','+x])
  if(data.length<2) continue
  const report=run(data.join('\n'))
  assert.equal(report.samples,data.length)
  assert.equal(report.segments,xs.filter((x,i)=>x!==null && (!i || xs[i-1]===null)).length)
  curves++
  for(const p of report.points){
    assert.equal(p.tau,0.5*p.factor)
    for (const [key,k] of [['allan',2],['hadamard',3]]){
      const ref=oracle(xs,p.factor,k)
      assert.equal(p[key]?.terms, ref?.terms)
      if(ref) assert.ok(Math.abs(p[key].value-ref.value)<1e-12)
      checked++
    }
  }
}
assert.equal(curves,6544)
console.log(curves+' traces, '+checked+' comparisons passed')
