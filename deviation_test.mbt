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
