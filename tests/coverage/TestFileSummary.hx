package coverage;

import instrument.coverage.CoverageContext;
import instrument.coverage.FieldInfo;
import instrument.coverage.TypeInfo;
import instrument.coverage.reporter.ConsoleCoverageFileSummaryReporter;
import utest.Assert;
import utest.ITest;

using Lambda;

class TestFileSummary implements ITest
{
  public function new()
  {
  }

  public function testParentFolder()
  {
    assertSummary("../src/Main.hx", "[../src/]", "Main.hx");
  }

  public function testCurrentFolder()
  {
    assertSummary("./src/Main.hx", "[./src/]", "Main.hx");
  }

  public function testNoFolder()
  {
    assertSummary("Main.hx", null, "Main.hx");
  }

  public function testSubtotalsOfFolders()
  {
    var context:CoverageContext = new CoverageContext();
    for (index => file in ["src/tools/Tool.hx", "src/Main.hx", "test/Other.hx"])
    {
      var type:TypeInfo = new TypeInfo(index, "", file, '$file:1', file, 1, 10);
      type.fields.push(new FieldInfo(index + 10, "run", '$file:2', 2, 4));
      context.addType(type);
    }
    context.calcStatistic([10 => 1, 12 => 1]);

    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);
    // only the columns for names and types
    var rows:Array<String> = [
      for (line in reporter.lines)
        if (line.contains("/")) ~/ {2,}/g.replace(line.split(" | ").slice(0, 2).join(" | "), " ").trim()
    ];
    Assert.same([
      "[src/]",
      "Main.hx | 0% 0/1",
      "tools/Tool.hx | 100% 1/1",
      "Sub-Total: [src/] | 50% 1/2",
      "[test/]",
      "Other.hx | 100% 1/1",
      "Sub-Total: [test/] | 100% 1/1",
      "Total: | 66.66% 2/3"
    ], rows);
  }

  public function testSubtotalOfFilesWithoutFolder()
  {
    var subtotals:Array<String> = getSummary(["First.hx", "Second.hx", "Third.hx"]).filter(line -> line.startsWith("Sub-Total:"));
    Assert.equals(1, subtotals.length);
    Assert.stringContains(" 0/3 ", subtotals[0]);
  }

  public function testUnrelatedFolders()
  {
    Assert.same(["[src/]", "[test/]"], getSummary(["src/Main.hx", "test/Other.hx"]).filter(line -> line.startsWith("[")));
  }

  /**
   * folders with more than 30 files get their own subtotal, files around them have to stay together
   */
  public function testLargeFolder()
  {
    var files:Array<String> = [for (index in 0...31) 'src/large/File$index.hx'];
    var subtotals:Array<String> = getSummary(files.concat(["src/First.hx", "src/Second.hx"])).filter(line -> line.startsWith("Sub-Total:"));
    Assert.equals(2, subtotals.length);
    Assert.stringContains(" 0/2 ", subtotals[0]);
    Assert.stringContains(" 0/31 ", subtotals[1]);
  }

  function getSummary(files:Array<String>):Array<String>
  {
    var context:CoverageContext = new CoverageContext();
    for (index => file in files)
    {
      context.addType(new TypeInfo(index, "", file, '$file:1', file, 1, 10));
    }
    context.calcStatistic([]);
    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);
    return reporter.lines;
  }

  function assertSummary(file:String, folderLine:Null<String>, fileColumn:String)
  {
    var context:CoverageContext = new CoverageContext();
    context.addType(new TypeInfo(1, "", "Main", file + ":1", file, 1, 10));
    context.calcStatistic(null);

    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);
    if (folderLine != null)
    {
      Assert.contains(folderLine, reporter.lines);
    }
    Assert.isTrue(reporter.lines.exists(line -> line.startsWith(fileColumn + " ")));
  }
}

class FileSummaryTestReporter extends ConsoleCoverageFileSummaryReporter
{
  static inline final MAX_PREFIXES:Int = 100;

  public final lines:Array<String> = [];

  var prefixCount:Int = 0;

  /**
   * turns a search for parent folders that never ends into a test failure
   */
  override function addPrefix(prefixCandidates:Map<String, Int>,
    prefix:String)
  {
    prefixCount++;
    if (prefixCount > MAX_PREFIXES)
    {
      throw 'too many prefixes, last one was $prefix';
    }
    super.addPrefix(prefixCandidates, prefix);
  }

  override function output(text:String)
  {
    lines.push(text);
  }
}
