package issues;

import coverage.TestFileSummary.FileSummaryTestReporter;
import haxe.DynamicAccess;
import haxe.Json;
import instrument.coverage.BranchInfo;
import instrument.coverage.BranchesInfo;
import instrument.coverage.CoverageContext;
import instrument.coverage.FieldInfo;
import instrument.coverage.TypeInfo;
import utest.Assert;

using Lambda;

/**
 * content of the report files and console reports
 */
class TestReporterIssues extends ReporterTestCase
{
  public function testEmmaMethodBranches()
  {
    var branches:BranchesInfo = new BranchesInfo(3, "Main.hx:2", 2, 2);
    branches.branches.push(new BranchInfo(4, "Main.hx:2", 2, 2));
    branches.branches.push(new BranchInfo(5, "Main.hx:2", 2, 2));
    Assert.equals("100% (2/2)", getEmmaMethodBranches([branches]));
  }

  public function testJaCoCoAttributes()
  {
    // from the official DTD, `true` for required attributes
    var attributes:Map<String, Map<String, Bool>> = [
      "report" => ["name" => true],
      "package" => ["name" => true],
      "class" => ["name" => true, "sourcefilename" => false],
      "method" => ["name" => true, "desc" => true, "line" => false],
      "sourcefile" => ["name" => true],
      "line" => ["nr" => true, "mi" => false, "ci" => false, "mb" => false, "cb" => false],
      "counter" => ["type" => true, "missed" => true, "covered" => true]
    ];
    var elements:Array<Xml> = [];
    collectElements(getJaCoCo("UnexecutedLines"), elements);
    var errors:Array<String> = [];
    for (element in elements)
    {
      var allowed:Map<String, Bool> = attributes[element.nodeName] ?? throw 'unknown element ${element.nodeName}';
      for (name in element.attributes())
      {
        if (!allowed.exists(name)) errors.push('unknown attribute $name in ${element.nodeName}');
      }
      for (name => isRequired in allowed)
      {
        if (isRequired && !element.exists(name)) errors.push('no $name in ${element.nodeName}');
      }
    }
    Assert.equals("", errors.join(", "));
  }

  public function testLcovBranchesOfExecutedConditions()
  {
    assertExecutedLinesHaveTakenBranches("UnexecutedLines");
  }

  /**
   * Codecov shows a line with 0 of 2 branches as missed
   */
  public function testCodecovNestedConditions()
  {
    var testcase:String = "NestedTernary";
    var report:{coverage:DynamicAccess<DynamicAccess<Any>>} = Json.parse(ProgramRunner.getReport(testcase, "coverage", "coverage-codecov-reporter"));
    var hits:Any = report.coverage['tests/issues/testcases/$testcase.hx']['${ProgramRunner.lineOf(testcase, "only one")}'];
    Assert.match(~/^[1-9]\d*\/\d+$/, '$hits');
  }

  public function testLineTotalOfFunctionsOnSameLine()
  {
    var type:TypeInfo = new TypeInfo(1, "", "Main", "Main.hx:1", "Main.hx", 1, 10);
    for (id => name in [2 => "first", 3 => "second"])
    {
      type.fields.push(new FieldInfo(id, name, "Main.hx:2", 2, 2));
    }
    var context:CoverageContext = new CoverageContext();
    context.addType(type);
    context.calcStatistic([]);
    Assert.equals(1, context.lineCount);
  }

  public function testSubtotalOfUnrelatedFolders()
  {
    var context:CoverageContext = new CoverageContext();
    for (index => file in ["src/Main.hx", "test/Other.hx"])
    {
      context.addType(new TypeInfo(index, "", file, '$file:1', file, 1, 10));
    }
    context.calcStatistic([]);
    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);
    Assert.same(["[src/]", "[test/]"], reporter.lines.filter(line -> line.startsWith("[")));
  }

  public function testSubtotalOfFilesWithoutFolder()
  {
    var context:CoverageContext = new CoverageContext();
    for (index => file in ["First.hx", "Second.hx", "Third.hx"])
    {
      context.addType(new TypeInfo(index, "", file, file + ":1", file, 1, 10));
    }
    context.calcStatistic([]);
    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);

    var subtotal:Null<String> = reporter.lines.find(line -> line.startsWith("Sub-Total:"));
    Assert.stringContains(" 0/3 ", subtotal ?? "no subtotal");
  }
}
