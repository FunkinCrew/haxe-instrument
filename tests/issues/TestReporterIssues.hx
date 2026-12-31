package issues;

import haxe.DynamicAccess;
import haxe.Json;
import haxe.Timer;
import coverage.TestFileSummary.FileSummaryTestReporter;
import instrument.coverage.BranchInfo;
import instrument.coverage.BranchesInfo;
import instrument.coverage.CoverageContext;
import instrument.coverage.ExpressionInfo;
import instrument.coverage.FieldInfo;
import instrument.coverage.TypeInfo;
import instrument.coverage.reporter.CodecovCoverageReporter;
import instrument.coverage.reporter.ConsoleCoverageSummaryReporter;
import instrument.coverage.reporter.EMMACoverageReporter;
import instrument.profiler.reporter.D3FlameHierarchyReporter;
import instrument.profiler.summary.HierarchicalData;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

using Lambda;

/**
 * content of the report files and console reports
 */
class TestReporterIssues implements ITest
{
  static inline final SHORT_FUNCTION_LINES:Int = 400;
  static inline final LENGTH_FACTOR:Int = 6;

  public function new()
  {
  }

  public function testLineTotalsMatchLcov()
  {
    var testcase:String = "UnexecutedLines";
    var lcov:String = getLcov(testcase);
    var covered:Int = lcovRecords(lcov, "DA").filter(record -> !record.endsWith(",0")).length;
    var total:Int = lcovRecords(lcov, "DA").length;
    Assert.isTrue(covered < total);

    var result:ProgramResult = ProgramRunner.run(testcase, ProgramRunner.instrument("coverage", testcase).concat(["-D", "coverage-console-summary-reporter"]));
    var totals:EReg = ~/lines +(\S+)/;
    Assert.isTrue(totals.match(result.output));
    Assert.equals('$covered/$total', totals.matched(1));
  }

  public function testLcovFunctionNamesAreUnique()
  {
    var names:Array<String> = [for (record in lcovRecords(getLcov("LcovRecords"), "FN")) record.substr(record.indexOf(",") + 1)];
    Assert.equals(4, names.length);
    for (index => name in names)
    {
      Assert.equals(index, names.indexOf(name), 'more than one function is named $name');
    }
  }

  public function testLcovListsAllBranches()
  {
    var lcov:String = getLcov("LcovRecords");
    Assert.equals(lcovRecords(lcov, "BRF")[0], '${lcovRecords(lcov, "BRDA").length}');
  }

  /**
   * order of child elements in the official DTD: counters are always last
   */
  public function testJaCoCoStructure()
  {
    var report:Xml = getJaCoCo("UnexecutedLines").firstElement();
    var elements:Array<Xml> = [];
    collectElements(report, elements);

    Assert.equals(0, elements.count(element -> element.nodeName == "srcfile"));
    Assert.equals(1, elements.count(element -> element.nodeName == "sourcefile"));
    for (element in elements)
    {
      var names:Array<String> = [for (child in element.elements()) child.nodeName];
      var firstCounter:Int = names.indexOf("counter");
      if (firstCounter >= 0)
      {
        Assert.same([], names.slice(firstCounter).filter(name -> name != "counter"), null, '<${element.nodeName}> has other elements after its counters');
      }
    }
  }

  public function testJaCoCoUnexecutedLines()
  {
    var elements:Array<Xml> = [];
    collectElements(getJaCoCo("UnexecutedLines"), elements);
    var line:Null<Xml> = elements.find(element -> element.nodeName == "line" && element.get("nr") == '${ProgramRunner.lineOf("UnexecutedLines", "never runs")}');
    Assert.notNull(line);
    Assert.equals("0", line?.get("ci"));
  }

  public function testCodecovEscapesPaths()
  {
    var file:String = "C:\\library\\new\\Main.hx";
    var reporter:CodecovTestReporter = new CodecovTestReporter();
    reporter.generateReport(makeContext(file, []));

    var report:{coverage:DynamicAccess<Any>} = Json.parse(reporter.text);
    Assert.same([file], report.coverage.keys());
  }

  public function testEmmaMethodBranches()
  {
    var branches:BranchesInfo = new BranchesInfo(3, "Main.hx:2", 2, 2);
    branches.branches.push(new BranchInfo(4, "Main.hx:2", 2, 2));
    branches.branches.push(new BranchInfo(5, "Main.hx:2", 2, 2));
    Assert.equals("100% (2/2)", getEmmaMethodBranches([branches]));
  }

  public function testEmmaMethodWithoutBranches()
  {
    var percentage:EReg = ~/^(0|100)% \(0\/0\)$/;
    var branches:String = getEmmaMethodBranches([]);
    Assert.isTrue(percentage.match(branches), 'invalid value: $branches');
  }

  public function testOverallCoverageWithoutData()
  {
    var overall:String = getOverallCoverage(new CoverageContext());
    Assert.isTrue(~/^(0|100)%$/.match(overall), 'invalid value: $overall');
  }

  public function testOverallCoverageOfLargeProject()
  {
    var context:CoverageContext = new CoverageContext();
    context.expressionCount = 300000;
    context.expressionsCovered = 300000;
    Assert.equals("100%", getOverallCoverage(context));
  }

  public function testFlameGraphOfLongSession()
  {
    var root:HierarchicalData = new HierarchicalData(null, null);
    // without a decimal point, the interpreter would keep calculating with integers
    var durationSeconds:Float = 3600.0;
    root.setDuration(durationSeconds);
    var reporter:FlameTestReporter = new FlameTestReporter();
    reporter.endProfiler([], root);

    var node:{value:Float} = Json.parse(reporter.text);
    Assert.floatEquals(durationSeconds * 1000 * 1000, node.value);
  }

  public function testSubtotalOfFilesWithoutFolder()
  {
    var context:CoverageContext = new CoverageContext();
    for (index => file in ["First.hx", "Second.hx", "Third.hx"])
    {
      context.addType(new TypeInfo(index, "", file, file + ":1", file, 1, 10));
    }
    context.calcStatistic(null);
    var reporter:FileSummaryTestReporter = new FileSummaryTestReporter();
    reporter.generateReport(context);

    var subtotal:Null<String> = reporter.lines.find(line -> line.startsWith("Sub-Total:"));
    Assert.stringContains(" 0/3 ", subtotal ?? "no subtotal");
  }

  /**
   * the same number of lines should take about as long in one function as in several shorter ones
   */
  public function testReportTimeOfLongFunctions()
  {
    var shortSeconds:Float = Timer.stamp();
    for (_ in 0...LENGTH_FACTOR)
    {
      makeFunction(SHORT_FUNCTION_LINES).calcStatistic(id -> 1);
    }
    shortSeconds = Timer.stamp() - shortSeconds;

    var longSeconds:Float = Timer.stamp();
    makeFunction(SHORT_FUNCTION_LINES * LENGTH_FACTOR).calcStatistic(id -> 1);
    longSeconds = Timer.stamp() - longSeconds;

    Assert.isTrue(longSeconds < shortSeconds * 3 + 0.05, 'takes $longSeconds s instead of $shortSeconds s');
  }

  function makeFunction(lines:Int):FieldInfo
  {
    var field:FieldInfo = new FieldInfo(0, "long", "Main.hx:1", 1, lines);
    for (line in 1...lines + 1)
    {
      field.expressions.push(new ExpressionInfo(line, 'Main.hx:$line', line, line));
    }
    return field;
  }

  /**
   * @return coverage data with a single function, everything in it is covered
   */
  function makeContext(file:String, branches:Array<BranchesInfo>):CoverageContext
  {
    var type:TypeInfo = new TypeInfo(1, "", "Main", '$file:1', file, 1, 10);
    var field:FieldInfo = new FieldInfo(2, "main", '$file:2', 2, 4);
    for (info in branches)
    {
      field.branches.push(info);
    }
    type.fields.push(field);

    var context:CoverageContext = new CoverageContext();
    context.addType(type);
    context.calcStatistic([for (id in 0...10) id => 1]);
    return context;
  }

  function getEmmaMethodBranches(branches:Array<BranchesInfo>):String
  {
    var reporter:EmmaTestReporter = new EmmaTestReporter();
    reporter.generateReport(makeContext("Main.hx", branches));
    var elements:Array<Xml> = [];
    collectElements(Xml.parse(reporter.text), elements);
    var method:Null<Xml> = elements.find(element -> element.nodeName == "method");
    if (method == null)
    {
      return "no method";
    }
    return [for (child in method.elements()) if (child.get("type").startsWith("block")) child.get("value")].join(", ");
  }

  function getOverallCoverage(context:CoverageContext):String
  {
    var reporter:SummaryTestReporter = new SummaryTestReporter();
    reporter.generateReport(context);
    var overall:Null<String> = reporter.lines.find(line -> line.startsWith("Overall:"));
    return overall == null ? "no overall coverage" : overall.substr("Overall:".length).trim();
  }

  function getLcov(testcase:String):String
  {
    return ProgramRunner.getReport(testcase, "coverage", "coverage-lcov-reporter");
  }

  function lcovRecords(lcov:String, type:String):Array<String>
  {
    return [for (line in lcov.split("\n")) if (line.startsWith('$type:')) line.substr(type.length + 1)];
  }

  function getJaCoCo(testcase:String):Xml
  {
    return Xml.parse(ProgramRunner.getReport(testcase, "coverage", "coverage-jacocoxml-reporter"));
  }

  function collectElements(parent:Xml, elements:Array<Xml>)
  {
    for (element in parent.elements())
    {
      elements.push(element);
      collectElements(element, elements);
    }
  }
}

class CodecovTestReporter extends CodecovCoverageReporter
{
  public var text:String = "";

  override function output(text:String)
  {
    this.text = text;
  }
}

class EmmaTestReporter extends EMMACoverageReporter
{
  public var text:String = "";

  override function output(text:String)
  {
    this.text = text;
  }
}

class FlameTestReporter extends D3FlameHierarchyReporter
{
  public var text:String = "";

  override function output(text:String)
  {
    this.text = text;
  }
}

class SummaryTestReporter extends ConsoleCoverageSummaryReporter
{
  public final lines:Array<String> = [];

  override function output(text:String)
  {
    lines.push(text);
  }
}
