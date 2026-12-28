///|
/// Read two unquoted fields per row: non-negative grid index and finite
/// measurement. The exact header 'tick,value' is optional. Blank lines
/// are ignored. Report syntax errors using one-based physical line numbers.
pub fn read_ticks(text : String) -> Array[Sample] raise TraceError {
  let samples : Array[Sample] = []
  let mut line_no = 0
  let mut first = true
  for raw in text.split("\n") {
    line_no += 1
    let line = raw.trim()
    if line.length() == 0 {
      continue
    }
    if first && line == "tick,value" {
      first = false
      continue
    }
    first = false
    let fields = line.split(",").to_array()
    if fields.length() != 2 {
      raise InvalidRow(line_no)
    }
    let tick_field = fields[0].trim()
    if tick_field.length() == 0 || tick_field.length() > 10 {
      raise InvalidRow(line_no)
    }
    for c in tick_field {
      if c < '0' || c > '9' {
        raise InvalidRow(line_no)
      }
    }
    let tick = @string.parse_int(tick_field, radix=10) catch {
      _ => raise InvalidRow(line_no)
    }
    let value = @string.parse_double(fields[1].trim()) catch {
      _ => raise InvalidRow(line_no)
    }
    if !value.is_finite() || tick < 0 {
      raise InvalidRow(line_no)
    }
    if samples.length() > 0 && tick <= samples[samples.length() - 1].tick {
      raise InvalidRow(line_no)
    }
    samples.push(Sample::{ tick, value, })
  }
  samples
}

///|
/// Powers of two with room for at least one pair, capped to the meter limit.
/// A gap can reduce the actual number of comparisons to zero.
pub fn octaves(n : Int32) -> Array[Int32] {
  let result = []
  let mut m = 1
  while m <= n / 2 && m <= 1000000 {
    result.push(m)
    m *= 2
  }
  result
}
