package instrument.coverage;

using Lambda;

/**
 * calculates how often each line of a file or function was executed.
 *
 * a line's count comes from the code starting on that line. lines where nothing starts, e.g. closing braces,
 * use the count of the innermost code around them, so a block that never ran is not hidden by covered code enclosing it.
 */
class LineHits
{
  /**
   * line numbers with a known count in ascending order
   */
  public final lines:Array<Int>;

  final startingCounts:Map<Int, Int>;
  final enclosing:Map<Int, EnclosingCode>;

  /**
   * @param fields functions of a single file with calculated coverage statistics
   */
  public function new(fields:Array<FieldInfo>)
  {
    lines = [];
    startingCounts = new Map<Int, Int>();
    enclosing = new Map<Int, EnclosingCode>();
    for (field in fields)
    {
      addField(field);
    }
    for (line in enclosing.keys())
    {
      lines.push(line);
    }
    lines.sort((a, b) -> a - b);
  }

  /**
   * @param types all types of a file with calculated coverage statistics
   * @param fileName only includes fields located in this file
   */
  public static function ofFile(types:Array<TypeInfo>, fileName:String):LineHits
  {
    return new LineHits([
      for (type in types)
        for (field in type.fields)
          if (field.location.locationFileName() == fileName) field
    ]);
  }

  /**
   * @param line line number
   * @return number of times line was executed, or `null` if line has no code
   */
  public function get(line:Int):Null<Int>
  {
    return startingCounts.get(line) ?? enclosing.get(line)?.count;
  }

  /**
   * @return number of lines that were executed at least once
   */
  public function countCovered():Int
  {
    return lines.count(line -> (get(line) ?? 0) > 0);
  }

  function addField(field:FieldInfo)
  {
    if (!field.isCovered())
    {
      addCode(field.startLine, field.endLine, 0);
    }
    for (expression in field.expressions)
    {
      addCode(expression.startLine, expression.endLine, expression.count);
    }
    for (branches in field.branches)
    {
      for (branch in branches.branches)
      {
        addCode(branch.startLine, branch.endLine, branch.count);
      }
    }
  }

  function addCode(startLine:Int, endLine:Int, count:Int)
  {
    var startingCount:Null<Int> = startingCounts.get(startLine);
    if (startingCount == null || startingCount < count)
    {
      startingCounts.set(startLine, count);
    }

    var lineCount:Int = endLine - startLine + 1;
    for (line in startLine...endLine + 1)
    {
      var current:Null<EnclosingCode> = enclosing.get(line);
      if (current == null || lineCount < current.lineCount || (lineCount == current.lineCount && count > current.count))
      {
        enclosing.set(line, {
          lineCount: lineCount,
          count: count
        });
      }
    }
  }
}

typedef EnclosingCode =
{
  var lineCount:Int;
  var count:Int;
}
