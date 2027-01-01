package instrument.coverage;

using Lambda;

class LineCoverage
{
  /**
   * `true` for covered lines, `false` for missed ones
   */
  final lines:Map<Int, Bool>;

  public function new()
  {
    lines = new Map<Int, Bool>();
  }

  /**
   * replaces the state of lines that were added before
   */
  public function addlines(start:Int, end:Int, covered:Bool)
  {
    for (line in start...end + 1)
    {
      lines.set(line, covered);
    }
  }

  public function lineCount():Int
  {
    return lines.count();
  }

  public function coveredCount():Int
  {
    return lines.count(covered -> covered);
  }
}
