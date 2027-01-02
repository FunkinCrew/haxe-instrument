package instrument.coverage.reporter;

import haxe.Json;
import haxe.macro.Compiler;

class CodecovCoverageReporter extends FileBaseReporter implements ICoverageReporter
{
  public function new(?fileName:Null<String>)
  {
    super(fileName, Compiler.getDefine("coverage-codecov-reporter"), "codecov.json");
  }

  public function generateReport(context:CoverageContext)
  {
    var text:StringBuf = new StringBuf();
    text.add('{"coverage": {');
    var first:Bool = true;
    for (file in context.files)
    {
      if (!first)
      {
        text.add(", ");
      }
      first = false;
      text.add('\n${Json.stringify(file.file)}: {');

      var lineCov:Map<Int, String> = makeLineCoverage(file);
      var lineNumbers:Array<Int> = [for (line => _ in lineCov) line];
      lineNumbers.sort((a, b) -> (a < b) ? -1 : 1);
      var firstLine:Bool = true;
      for (line in lineNumbers)
      {
        if (!firstLine)
        {
          text.add(", ");
        }
        firstLine = false;
        text.add('"$line": ${lineCov.get(line)}');
      }

      text.add("}");
    }

    text.add("\n}}");
    output(text.toString());
  }

  function makeLineCoverage(file:FileInfo):Map<Int, String>
  {
    var fileName = file.file;
    var hits:LineHits = LineHits.ofFile(file.types, fileName);
    var coverage:Map<Int, String> = [for (line in hits.lines) line => '${hits.get(line)}'];

    var totals:Map<Int, Int> = new Map<Int, Int>();
    var taken:Map<Int, Int> = new Map<Int, Int>();
    for (branch in BranchHits.ofFile(file.types, fileName, hits))
    {
      totals.set(branch.line, (totals.get(branch.line) ?? 0) + 1);
      if (branch.count > 0)
      {
        taken.set(branch.line, (taken.get(branch.line) ?? 0) + 1);
      }
    }
    for (line => total in totals)
    {
      var lineTaken:Int = taken.get(line) ?? 0;
      if (lineTaken < total)
      {
        coverage.set(line, '"$lineTaken/$total"');
      }
    }
    return coverage;
  }
}
