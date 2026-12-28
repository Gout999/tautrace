///|
// NIST SP 1065 §12.4, equation 73 and Table 31. The seed is observation 0.
// Use Int64 before multiplication to avoid overflowing a 32-bit Int.
test "portable NIST record, six published estimates at m=1,10,100" {
  let mut state = 1234567890L
  let y = Array::makei(1000, _ => {
    let z = state.to_double() / 2147483647.0
    state = state * 16807L % 2147483647L
    z
  })
  let reference = [
    (1, 0.2922319, 0.2943883),
    (10, 0.09159953, 0.09581083),
    (100, 0.03241343, 0.03237638),
  ]
  for row in reference {
    let (m, a, h) = row
    let tolerance = if m == 1 { 5.0e-8 } else { 5.0e-9 }
    let oa = @tautrace.oadev(y, m).unwrap()
    let oh = @tautrace.ohdev(y, m).unwrap()
    assert_true((oa.value - a).abs() < tolerance && oa.terms == 1001 - 2 * m)
    assert_true((oh.value - h).abs() < tolerance && oh.terms == 1001 - 3 * m)
  }
}
