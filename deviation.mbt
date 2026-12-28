///|
/// An estimate and the number of overlapping terms that contributed to it.
#derive(Eq, ToJson)
pub(all) struct Estimate {
  value : Double
  terms : Int32
}

///|
/// Estimators expect finite data on a regular sample grid.
#derive(Eq, ToJson)
pub(all) suberror TraceError {
  InvalidFactor(Int32)
  InvalidPeriod
  OutOfOrder(Int32)
  InvalidRow(Int32)
  NonFiniteInput(Int32)
  ArithmeticOverflow
}

///|
/// Calculate overlapping Allan deviation from rates. Returns None when no
/// pair of complete adjacent windows is available. Avoid subtracting two
/// large running totals by removing the common offset before summation.
pub fn oadev(rates : Array[Double], m : Int32) -> Estimate? raise TraceError {
  batch(rates, m, false)
}

///|
/// Overlapping Hadamard deviation. The second difference of three adjacent
/// block means cancels a linear ramp in the input rates.
pub fn ohdev(rates : Array[Double], m : Int32) -> Estimate? raise TraceError {
  batch(rates, m, true)
}

///|
/// Store a scaled sum of squares so extremely small deviations do not
/// disappear when squared, and large ones do not overflow prematurely.
priv struct Power {
  mut peak : Double
  mut sum : Double
  mut count : Int32
}

///|
fn Power::new() -> Power {
  { peak: 0.0, sum: 0.0, count: 0, }
}

///|
fn Power::record(self : Power, delta : Double) -> Unit {
  self.count += 1
  let a = delta.abs()
  if !a.is_finite() {
    self.sum = a
  } else if a > self.peak {
    let ratio = self.peak / a
    self.sum = 1.0 + self.sum * ratio * ratio
    self.peak = a
  } else if a != 0.0 {
    let ratio = a / self.peak
    self.sum += ratio * ratio
  }
}

///|
fn Power::estimate(
  self : Power,
  divisor : Double,
) -> Estimate? raise TraceError {
  if self.count == 0 {
    return None
  }
  let value = self.peak * (self.sum / (divisor * self.count.to_double())).sqrt()
  if !value.is_finite() {
    raise ArithmeticOverflow
  }
  Some({ value, terms: self.count, })
}

///|
fn batch(
  rates : Array[Double],
  m : Int32,
  hadamard : Bool,
) -> Estimate? raise TraceError {
  let blocks = if hadamard { 3 } else { 2 }
  if m <= 0 {
    raise InvalidFactor(m)
  }
  for i, x in rates {
    if !x.is_finite() {
      raise NonFiniteInput(i)
    }
  }
  if m > rates.length() / blocks {
    return None
  }
  let sums = [0.0]
  for x in rates {
    sums.push(sums[sums.length() - 1] + (x - rates[0]))
  }
  let energy = Power::new()
  for i in 0..<(rates.length() - blocks * m + 1) {
    let a = sums[i + m] - sums[i]
    let b = sums[i + 2 * m] - sums[i + m]
    let diff = if hadamard {
      let c = sums[i + 3 * m] - sums[i + 2 * m]
      c - b - (b - a)
    } else {
      b - a
    }
    energy.record(diff / m.to_double())
  }
  energy.estimate(if hadamard { 6.0 } else { 2.0 })
}
