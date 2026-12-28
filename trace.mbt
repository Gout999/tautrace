///|
/// One reading from a regular grid. Skip an index for each lost sample.
#derive(Eq, ToJson)
pub(all) struct Sample {
  tick : Int32
  value : Double
}

///|
/// A single point on the stability curve. Tau is measured in seconds.
#derive(Eq, ToJson)
pub(all) struct Point {
  factor : Int32
  tau : Double
  allan : Estimate?
  hadamard : Estimate?
}

///|
/// Segment count is zero for an empty input.
#derive(Eq, ToJson)
pub(all) struct Report {
  samples : Int32
  segments : Int32
  points : Array[Point]
}

///|
/// Evaluate any ordered list of factors. Each factor is processed separately
/// so memory usage depends on the largest one. Duplicate or negative ticks
/// and invalid observations raise an error with the zero-based sample index.
pub fn trace(
  data : Array[Sample],
  seconds : Double,
  factors : Array[Int32],
) -> Report raise TraceError {
  let segments = validate(data, seconds)
  let points = []
  for factor in factors {
    if factor < 1 || factor > 1000000 {
      raise InvalidFactor(factor)
    }
    let tau = seconds * factor.to_double()
    if !tau.is_finite() {
      raise ArithmeticOverflow
    }
    if factor > data.length() / 2 {
      points.push({ factor, tau, allan: None, hadamard: None, })
      continue
    }
    let meter = Meter::new(factor)
    for i, s in data {
      if i > 0 && s.tick - data[i - 1].tick > 1 {
        meter.gap()
      }
      meter.push(s.value)
    }
    points.push({
      factor,
      tau,
      allan: meter.allan(),
      hadamard: meter.hadamard(),
    })
  }
  { samples: data.length(), segments, points, }
}

///|
fn validate(data : Array[Sample], seconds : Double) -> Int32 raise TraceError {
  if !seconds.is_finite() || seconds <= 0.0 {
    raise InvalidPeriod
  }
  let mut segments = 0
  for i, s in data {
    if s.tick < 0 || (i > 0 && s.tick <= data[i - 1].tick) {
      raise OutOfOrder(i)
    }
    if !s.value.is_finite() {
      raise NonFiniteInput(i)
    }
    if i == 0 || s.tick - data[i - 1].tick > 1 {
      segments += 1
    }
  }
  segments
}

///|
/// Differentiate adjacent clock time errors (seconds) to fractional frequency.
/// The output tick labels the start of the observed interval. Never infer
/// an average rate over a missing tick. Isolated observations produce no rate.
pub fn phase_to_rates(
  offsets : Array[Sample],
  seconds : Double,
) -> Array[Sample] raise TraceError {
  ignore(validate(offsets, seconds))
  let out = []
  for i in 1..<offsets.length() {
    let from = offsets[i - 1]
    let to = offsets[i]
    if to.tick - from.tick == 1 {
      let value = (to.value - from.value) / seconds
      if !value.is_finite() {
        raise ArithmeticOverflow
      }
      out.push({ tick: from.tick, value, })
    }
  }
  out
}
