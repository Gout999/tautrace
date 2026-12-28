///|
/// Browser entry point. Consume the same input as the CLI. When
/// compact=true, intentionally remove gaps as a comparison baseline.
#export_name("measure")
pub fn measure(text : String, seconds : Double, compact : Bool) -> String {
  let rows = @tautrace.read_ticks(text) catch {
    @tautrace.InvalidRow(i) =>
      return "{\"error\":\"Invalid CSV at line \{i}. Expected increasing integer ticks and finite values.\"}"
    _ => return "{\"error\":\"Invalid input.\"}"
  }
  if rows.length() < 2 || rows.length() > 50000 {
    return "{\"error\":\"Supply 2 to 50,000 observations.\"}"
  }
  if compact {
    for i, s in rows {
      rows[i] = { tick: i, value: s.value, }
    }
  }
  let result = @tautrace.trace(rows, seconds, @tautrace.octaves(rows.length())) catch {
    @tautrace.InvalidPeriod =>
      return "{\"error\":\"The sample period must be positive.\"}"
    _ => return "{\"error\":\"Numbers exceed the supported range.\"}"
  }
  @json.to_json(result).stringify()
}
