///|
/// An estimate and the number of overlapping terms that contributed to it.
#derive(Eq)
pub(all) struct Estimate {
  value : Double
  terms : Int32
}

///|
/// Estimators expect finite data on a regular sample grid.
#derive(Eq)
pub(all) suberror TraceError {
  InvalidFactor(Int32)
  NonFiniteInput(Int32)
  ArithmeticOverflow
}

///|
/// Calculate overlapping Allan deviation from rates. Returns None when no
/// pair of complete adjacent windows is available. Avoid subtracting two
/// large running totals by removing the common offset before summation.
pub fn oadev(rates : Array[Double], m : Int32) -> Estimate? raise TraceError {
  if m <= 0 {
    raise InvalidFactor(m)
  }
  for i, x in rates {
    if !x.is_finite() {
      raise NonFiniteInput(i)
    }
  }
  if m > rates.length() / 2 {
    return None
  }
  let sums = [0.0]
  for x in rates {
    sums.push(sums[sums.length() - 1] + (x - rates[0]))
  }
  let terms = rates.length() - 2 * m + 1
  let mut total = 0.0
  for i in 0..<terms {
    let d = (sums[i + 2 * m] - sums[i + m] - (sums[i + m] - sums[i])) /
      m.to_double()
    total += d * d
  }
  let value = (total / (2.0 * terms.to_double())).sqrt()
  if !value.is_finite() {
    raise ArithmeticOverflow
  }
  Some({ value, terms, })
}
