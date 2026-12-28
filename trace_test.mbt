///|
test "tick jumps between flat lines must not turn into noise" {
  let ticks = [0, 1, 2, 4, 5, 6]
  let data : Array[@tautrace.Sample] = ticks.map(tick => {
    tick,
    value: if tick < 3 {
      0.0
    } else {
      100.0
    },
  })
  let trace = @tautrace.trace(data, 0.25, [2, 1, 8])
  assert_true(trace.samples == 6 && trace.segments == 2)
  assert_true(trace.points[0].allan is None)
  let p = trace.points[1]
  assert_true(p.tau == 0.25 && p.factor == 1)
  assert_true(p.allan.unwrap().value == 0.0 && p.allan.unwrap().terms == 4)
  assert_true(p.hadamard.unwrap().terms == 2)
  assert_true(trace.points[2].hadamard is None)
  let joined = @tautrace.oadev(data.map(s => s.value), 1).unwrap()
  assert_true((joined.value - 1000.0.sqrt()).abs() < 1.0e-12)
}

///|
test "validate input even when there are too few samples" {
  let a : @tautrace.Sample = { tick: 1, value: 1.0, }
  assert_true(
    (Ok(@tautrace.trace([a, a], 1.0, [8])) catch { e => Err(e) })
    is Err(@tautrace.OutOfOrder(1)),
  )
  assert_true(
    (Ok(@tautrace.trace([], 0.0, [])) catch { e => Err(e) })
    is Err(@tautrace.InvalidPeriod),
  )
  assert_true(
    (Ok(@tautrace.trace([], 1.0, [0])) catch { e => Err(e) })
    is Err(@tautrace.InvalidFactor(0)),
  )
  assert_true(
    (Ok(@tautrace.oadev([0.0 / 0.0], 4)) catch { e => Err(e) })
    is Err(@tautrace.NonFiniteInput(0)),
  )
  assert_true(
    (Ok(@tautrace.Meter::new(1000001)) catch { e => Err(e) })
    is Err(@tautrace.InvalidFactor(_)),
  )
  assert_true(
    (Ok(@tautrace.trace([], 1.0e308, [2])) catch { e => Err(e) })
    is Err(@tautrace.ArithmeticOverflow),
  )
  let empty = @tautrace.trace([], 1.0, [1])
  assert_true(empty.segments == 0 && empty.points[0].allan is None)
}
