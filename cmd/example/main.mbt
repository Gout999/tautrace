///|
fn main {
  let y = [892.0, 809.0, 823.0, 798.0, 671.0, 644.0, 883.0, 903.0, 677.0]
  for m in [1, 2, 4] {
    if @tautrace.oadev(y, m) is Some(point) {
      println("m=\{m}  OADEV=\{point.value}  terms=\{point.terms}")
    }
  }
}
