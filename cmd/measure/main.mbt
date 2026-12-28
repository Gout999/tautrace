///|
fn main {
  let args = @env.args()
  if args.length() != 3 {
    println("Usage: measure SECONDS 'TICK,VALUE<newline>TICK,VALUE...'")
    @env.exit(2)
  }
  let seconds = @string.parse_double(args[1][:]) catch {
    _ => {
      println("Invalid sample period")
      @env.exit(2)
    }
  }
  let rows = @tautrace.read_ticks(args[2]) catch {
    @tautrace.InvalidRow(i) => {
      println("Bad row at line \{i}")
      @env.exit(2)
    }
    _ => {
      println("Invalid data")
      @env.exit(2)
    }
  }
  if rows.length() < 2 {
    println("Supply at least two rows")
    @env.exit(2)
  }
  let report = @tautrace.trace(rows, seconds, @tautrace.octaves(rows.length())) catch {
    e => {
      println(@json.to_json(e).stringify())
      @env.exit(2)
    }
  }
  println(@json.to_json(report).stringify())
}
