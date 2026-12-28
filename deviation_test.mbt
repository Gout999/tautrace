///|
test "two complete windows give exactly one term" {
  assert_true(@tautrace.oadev([1.0, 2.0, 3.0], 2) is None)
  let e = @tautrace.oadev([1.0, 2.0, 3.0, 4.0], 2).unwrap()
  assert_true(e.terms == 1)
  assert_true((e.value - 2.0.sqrt()).abs() < 1.0e-12)
}

///|
test "a large DC offset does not change the result" {
  let a = @tautrace.oadev([1.0, 2.0, 3.0, 4.0, 5.0], 2).unwrap()
  let b = @tautrace.oadev([1.0, 2.0, 3.0, 4.0, 5.0].map(x => x + 1.0e14), 2).unwrap()
  assert_true(a == b && a.terms == 2)
  assert_true(@tautrace.oadev([11.0, 11.0, 11.0], 1).unwrap().value == 0.0)
}

///|
test "NBS nine observations match NIST SP 1065 Tables 29 and 30" {
  let y = [892.0, 809.0, 823.0, 798.0, 671.0, 644.0, 883.0, 903.0, 677.0]
  assert_true((@tautrace.oadev(y, 1).unwrap().value - 91.22945).abs() < 5.0e-6)
  assert_true((@tautrace.oadev(y, 2).unwrap().value - 85.95287).abs() < 5.0e-6)
}

///|
test "OHDEV rejects a linear rate trend" {
  let ramp = Array::makei(18, i => 4.0 * i.to_double() - 5.0)
  assert_true(@tautrace.ohdev(ramp, 7) is None)
  for m in 1..<7 {
    let e = @tautrace.ohdev(ramp, m).unwrap()
    assert_true(e.value == 0.0 && e.terms == 19 - 3 * m)
  }
}

///|
test "NBS overlapping Hadamard reference values" {
  let y = [892.0, 809.0, 823.0, 798.0, 671.0, 644.0, 883.0, 903.0, 677.0]
  assert_true((@tautrace.ohdev(y, 1).unwrap().value - 70.80607).abs() < 5.0e-6)
  assert_true((@tautrace.ohdev(y, 2).unwrap().value - 85.61487).abs() < 5.0e-6)
}

///|
test "scaled accumulator tolerates squares outside the range of Double" {
  for x in [1.0e-200, 1.0e200] {
    let e = @tautrace.oadev([0.0, x, 0.0], 1).unwrap()
    assert_true((e.value / x - 0.5.sqrt()).abs() < 1.0e-14)
  }
}
