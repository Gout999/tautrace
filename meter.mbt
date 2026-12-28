///|
/// An online estimator retaining only m samples and 2m window sums.
/// Each tick takes constant time. A gap discards pending windows while
/// preserving all previously completed contributions.
struct Meter {
  m : Int32
  samples : FixedArray[Double]
  windows : FixedArray[Double]
  mut base : Double
  mut size : Int32
  mut total : Int32
  mut sum : Double
  mut correction : Double
  allan : Power
  hadamard : Power
}

///|
/// Limit each allocation to 3 million doubles (24 MB of numeric payload).
pub fn Meter::new(m : Int32) -> Meter raise TraceError {
  if m < 1 || m > 1000000 {
    raise InvalidFactor(m)
  }
  {
    m,
    samples: FixedArray::make(m, 0.0),
    windows: FixedArray::make(2 * m, 0.0),
    base: 0.0,
    size: 0,
    total: 0,
    sum: 0.0,
    correction: 0.0,
    allan: Power::new(),
    hadamard: Power::new(),
  }
}

///|
/// Start a fresh continuous segment. Stale ring entries cannot be read
/// until the new segment has replaced the corresponding slots.
pub fn Meter::gap(self : Meter) -> Unit {
  self.size = 0
  self.sum = 0.0
  self.correction = 0.0
}

///|
/// Neumaier summation for each insertion and eviction.
fn Meter::add(self : Meter, x : Double) -> Unit {
  let s = self.sum + x
  self.correction += if self.sum.abs() >= x.abs() {
    self.sum - s + x
  } else {
    x - s + self.sum
  }
  self.sum = s
}

///|
/// Supply a finite rate. Call gap() whenever one or more ticks are missing.
pub fn Meter::push(self : Meter, rate : Double) -> Unit raise TraceError {
  if !rate.is_finite() {
    raise NonFiniteInput(self.total)
  }
  if self.total == 2147483647 {
    raise ArithmeticOverflow
  }
  let m = self.m
  let n = self.size
  if n == 0 {
    self.base = rate
  }
  let x = rate - self.base
  if !x.is_finite() {
    raise ArithmeticOverflow
  }
  let idx = n % m
  if n >= m {
    self.add(-self.samples[idx])
  }
  self.samples[idx] = x
  self.add(x)
  self.size += 1
  self.total += 1
  if self.size < m {
    return
  }
  let here = n % (2 * m)
  // Divide after differencing to avoid rounding each mean separately.
  let window = self.sum + self.correction
  if self.size >= 2 * m {
    let prev = self.windows[(here + m) % (2 * m)]
    self.allan.record((window - prev) / m.to_double())
    if self.size >= 3 * m {
      let oldest = self.windows[here]
      self.hadamard.record((window - prev - (prev - oldest)) / m.to_double())
    }
  }
  self.windows[here] = window
}

///|
/// Read a snapshot without consuming it.
pub fn Meter::allan(self : Meter) -> Estimate? raise TraceError {
  self.allan.estimate(2.0)
}

///|
/// Read a snapshot of the drift-resistant statistic.
pub fn Meter::hadamard(self : Meter) -> Estimate? raise TraceError {
  self.hadamard.estimate(6.0)
}
