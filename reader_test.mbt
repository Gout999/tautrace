///|
test "read measurements and preserve tick indices" {
  let xs = @tautrace.read_ticks("tick,value\r\n0, 1.0\r\n\r\n 3,-2e-3\n4,0\n")
  assert_true(xs.length() == 3 && xs[1].tick == 3 && xs[1].value == -0.002)
  assert_true(@tautrace.read_ticks("00,3\n01,4")[1].tick == 1)
  assert_true(@tautrace.octaves(1) == [])
  assert_true(@tautrace.octaves(16) == [1, 2, 4, 8])
}

///|
test "bad readings fail on their original line" {
  for
    bad in [
      "1,2", "0,2", "3,na", "-1,2", "3,", "3,1,2", "3,1e999", "4.5,3", "4294967296,4",
      "3,NaN",
    ] {
    let res = Ok(@tautrace.read_ticks("tick,value\r\n1,3\n\n" + bad)) catch {
      e => Err(e)
    }
    assert_true(res is Err(@tautrace.InvalidRow(4)))
  }
}
