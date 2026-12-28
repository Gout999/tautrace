// End-to-end throughput of the compiled JS export, including CSV and JSON.
// Report medians locally. The repeatability check is independent of speed.
import {performance} from 'node:perf_hooks'
import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const js = readFileSync('_build/js/release/build/bridge/bridge.js')
const {measure} = await import('data:text/javascript;base64,'+js.toString('base64'))
console.log(process.platform,process.arch,process.version)
console.log('rows,segments,scales,valid_m1,median_ms,rows_per_sec')
for(const n of [1000,10000,50000]){
  // One missing tick per 997 readings. Every run has a different DC level.
  const text = Array.from({length:n},(_,i)=>{
    const run=Math.floor(i/997)
    const reading=(i*37%113-56)/32+run*4
    return (i+run)+','+reading
  }).join('\n')
  const sample=measure(text,0.01,false)
  const result=JSON.parse(sample)
  const segments=Math.ceil(n/997)
  assert.equal(result.segments,segments)
  assert.equal(result.samples,n)
  assert.equal(result.points[0].allan.terms,n-segments)
  assert.equal(result.points.length,Math.floor(Math.log2(n)))
  // For every scale, independently count terms in the full runs and the tail.
  for(const p of result.points){
    for(const [key,k] of [['allan',2],['hadamard',3]]){
      const count=Math.floor(n/997)*Math.max(0,998-k*p.factor)+Math.max(0,n%997+1-k*p.factor)
      assert.equal(p[key]?.terms??0,count)
    }
  }
  const times=[]
  for(let rep=0;rep<10;rep++) {
    const start=performance.now()
    const actual=measure(text,0.01,false)
    const elapsed=performance.now()-start
    assert.equal(actual,sample)
    if(rep>=3) times.push(elapsed)
  }
  const median=times.sort((a,b)=>a-b)[3]
  console.log([n,segments,result.points.length,n-segments,median.toFixed(2),Math.round(n*1000/median)].join(','))
}
