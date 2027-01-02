package coverage;

/**
 * part of an LCOV report about one source file.
 * parsing throws an exception if the report doesn't follow the format described in `man geninfo`
 */
class LcovFile
{
  public final name:String;

  /**
   * start lines of functions by name
   */
  public final functionLines:Map<String, Int> = new Map<String, Int>();

  /**
   * number of calls by function name
   */
  public final functionHits:Map<String, Int> = new Map<String, Int>();

  /**
   * how often each branch was taken, `-` for never. branches of the same block have the same line and block id
   */
  public final branches:Array<LcovBranch> = [];

  /**
   * number of executions by line number
   */
  public final lineHits:Map<Int, Int> = new Map<Int, Int>();

  /**
   * values of summary records like `LF` and `LH`
   */
  public final totals:Map<String, Int> = new Map<String, Int>();

  function new(name:String)
  {
    this.name = name;
  }

  public static function parse(text:String):Array<LcovFile>
  {
    var files:Array<LcovFile> = [];
    var file:Null<LcovFile> = null;
    for (line in text.split("\n"))
    {
      if (line.length <= 0 || line.startsWith("TN:"))
      {
        continue;
      }
      if (line.startsWith("SF:"))
      {
        if (file != null)
        {
          throw 'no end_of_record for ${file.name}';
        }
        file = new LcovFile(line.substr(3));
        continue;
      }
      if (file == null)
      {
        throw 'not part of a file: $line';
      }
      if (line == "end_of_record")
      {
        files.push(file);
        file = null;
        continue;
      }
      file.addRecord(line);
    }
    if (file != null)
    {
      throw 'no end_of_record for ${file.name}';
    }
    return files;
  }

  function addRecord(record:String)
  {
    var number:EReg = ~/^(FNF|FNH|BRF|BRH|LF|LH):(\d+)$/;
    var line:EReg = ~/^DA:(\d+),(\d+)$/;
    var functionLine:EReg = ~/^FN:(\d+),([^,]+)$/;
    var functionHit:EReg = ~/^FNDA:(\d+),([^,]+)$/;
    var branch:EReg = ~/^BRDA:(\d+),(\d+),(\d+),(\d+|-)$/;
    if (number.match(record))
    {
      addUnique(totals, number.matched(1), number.matched(2), record);
    }
    else if (line.match(record))
    {
      addUnique(lineHits, parseNumber(line.matched(1)), line.matched(2), record);
    }
    else if (functionLine.match(record))
    {
      addUnique(functionLines, functionLine.matched(2), functionLine.matched(1), record);
    }
    else if (functionHit.match(record))
    {
      addUnique(functionHits, functionHit.matched(2), functionHit.matched(1), record);
    }
    else if (branch.match(record))
    {
      branches.push({line: parseNumber(branch.matched(1)), block: branch.matched(2), taken: branch.matched(4)});
    }
    else
    {
      throw 'invalid record: $record';
    }
  }

  static function addUnique<K>(values:Map<K, Int>, key:K, value:String, record:String)
  {
    if (values.exists(key))
    {
      throw 'duplicate record: $record';
    }
    values.set(key, parseNumber(value));
  }

  static function parseNumber(text:String):Int
  {
    return Std.parseInt(text) ?? throw 'not a number: $text';
  }

  /**
   * `lcov --branch-coverage` only accepts taken branches on executed lines, and executed lines with branches need a taken one
   *
   * @return lines breaking these rules
   */
  public function findInconsistentBranches():Array<Int>
  {
    var takenLines:Map<Int, Bool> = new Map<Int, Bool>();
    for (branch in branches)
    {
      takenLines.set(branch.line, takenLines.exists(branch.line) && takenLines[branch.line] || branch.taken != "-");
    }
    return [for (line => isTaken in takenLines) if (!lineHits.exists(line) || isTaken != (lineHits[line] > 0)) line];
  }

  /**
   * @return every block as its line and how often its branches were taken in ascending order, e.g. `7: - 2`
   */
  public function describeBranches():Array<String>
  {
    var blocks:Map<String, Array<String>> = new Map<String, Array<String>>();
    for (branch in branches)
    {
      var key:String = '${branch.line},${branch.block}';
      var taken:Array<String> = blocks.get(key) ?? [];
      taken.push(branch.taken);
      blocks.set(key, taken);
    }
    var result:Array<String> = [];
    for (key => taken in blocks)
    {
      taken.sort(Reflect.compare);
      result.push('${key.split(",")[0]}: ${taken.join(" ")}');
    }
    result.sort(Reflect.compare);
    return result;
  }
}

typedef LcovBranch =
{
  var line:Int;
  var block:String;
  var taken:String;
}
