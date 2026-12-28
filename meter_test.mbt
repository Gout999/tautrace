///|
test "missing samples stop windows across a discontinuity" {
  let meter = @tautrace.Meter::new(2)
  for x in [0.0, 0.0, 0.0] {
    meter.push(x)
  }
  meter.gap()
  for x in [100.0, 100.0, 100.0] {
    meter.push(x)
  }
  assert_true(meter.allan() is None)
  meter.push(100.0)
  let r = meter.allan().unwrap()
  assert_true(r.terms == 1 && r.value == 0.0)
  meter.gap()
  meter.gap()
  for x in [10.0, 10.0, 10.0, 10.0, 10.0, 10.0] {
    meter.push(x)
  }
  assert_true(meter.allan().unwrap().terms == 4)
  assert_true(meter.hadamard().unwrap().terms == 1)
}

///|
test "pool sums of squares by valid term count, including zeros" {
  let a = @tautrace.Meter::new(1)
  for x in [0.0, 2.0] {
    a.push(x)
  }
  a.gap()
  for x in [50.0, 50.0, 50.0, 50.0] {
    a.push(x)
  }
  let est = a.allan().unwrap()
  assert_true(est.terms == 4 && est.value == 0.5.sqrt())
  assert_true(a.hadamard().unwrap().value == 0.0)
}

///|
test "sliding windows agree with batch at each prefix" {
  for m in [1, 2, 3, 7, 11] {
    let a = @tautrace.Meter::new(m)
    let y = []
    for i in 0..<120 {
      let x = ((i * 413 + 11) % 71).to_double() * 0.25 + 1.0e10
      a.push(x)
      y.push(x)
      assert_true(a.allan() == @tautrace.oadev(y, m))
      assert_true(a.hadamard() == @tautrace.ohdev(y, m))
    }
  }
}
