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

///|
test "no derivative crosses a missing interval" {
  let xs : Array[@tautrace.Sample] = [
    { tick: 1, value: 1.0, },
    { tick: 2, value: 1.25, },
    { tick: 5, value: 400.0, },
    { tick: 6, value: 400.25, },
    { tick: 7, value: 400.5, },
    { tick: 10, value: 1.0, },
  ]
  let y = @tautrace.phase_to_rates(xs, 0.5)
  assert_true(y.length() == 3 && y[0].tick == 1 && y[1].tick == 5)
  assert_true(y[0].value == 0.5 && y[1].value == 0.5)
  let p = @tautrace.trace(y, 0.5, [1])
  assert_true(p.segments == 2 && p.points[0].allan.unwrap().terms == 1)
}

///|
test "integrating rate then differentiating cancels the arbitrary epoch" {
  let y = [892.0, 809.0, 823.0, 798.0, 671.0, 644.0, 883.0, 903.0, 677.0]
  let offsets : Array[@tautrace.Sample] = [{ tick: 0, value: 42.0, }]
  for i, v in y {
    offsets.push({ tick: i + 1, value: offsets[i].value + v * 0.125, })
  }
  let rates = @tautrace.phase_to_rates(offsets, 0.125)
  assert_true(rates.map(x => x.value) == y)
  assert_true(@tautrace.phase_to_rates([], 1.0).is_empty())
}
