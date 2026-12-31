package coverage;

import instrument.coverage.CoverageContext;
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
