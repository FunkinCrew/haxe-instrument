package issues.fixed;

import coverage.LcovFile;
import haxe.DynamicAccess;
import haxe.Json;
import haxe.Timer;
import instrument.coverage.BranchInfo;
import instrument.coverage.BranchesInfo;
import instrument.coverage.CoverageContext;
import instrument.coverage.ExpressionInfo;
import instrument.coverage.FieldInfo;
import instrument.coverage.Percentage;
import instrument.coverage.TypeInfo;
import instrument.coverage.reporter.LcovCoverageReporter;
import instrument.profiler.summary.HierarchicalData;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import issues.ReporterTestCase.CodecovTestReporter;
import issues.ReporterTestCase.FlameTestReporter;
import issues.ReporterTestCase;
import sys.io.File;
import utest.Assert;

using Lambda;

class TestFixedReporterIssues extends ReporterTestCase
{
  static inline final SHORT_FUNCTION_LINES:Int = 400;
  static inline final LENGTH_FACTOR:Int = 6;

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

  public function testEmmaMethodWithoutBranches()
  {
    var percentage:EReg = ~/^(0|100)% \(0\/0\)$/;
    var branches:String = getEmmaMethodBranches([]);
    Assert.isTrue(percentage.match(branches), 'invalid value: $branches');
  }

  public function testEmmaMethodBranches()
  {
    var branches:BranchesInfo = new BranchesInfo(3, "Main.hx:2", 2, 2);
    branches.branches.push(new BranchInfo(4, "Main.hx:2", 2, 2));
    branches.branches.push(new BranchInfo(5, "Main.hx:2", 2, 2));
    Assert.equals("100% (2/2)", getEmmaMethodBranches([branches]));
  }

  public function testLineTotalsOfFunctionsOnSameLine()
  {
    var context:CoverageContext = new CoverageContext();
    for (id => name in [1 => "First", 2 => "Second"])
    {
      var type:TypeInfo = new TypeInfo(id, "", name, "Main.hx:1", "Main.hx", 1, 1);
      type.fields.push(new FieldInfo(id + 10, "covered", "Main.hx:1", 1, 1));
      type.fields.push(new FieldInfo(id + 20, "missed", "Main.hx:1", 1, 1));
      for (field in type.fields)
      {
        field.expressions.push(new ExpressionInfo(field.id + 20, "Main.hx:1", 1, 1));
      }
      context.addType(type);
    }
    context.calcStatistic([11 => 1, 31 => 1]);

    Assert.equals("1/1", '${context.linesCovered}/${context.lineCount}');
    Assert.equals("1/1", '${context.packages[0].linesCovered}/${context.packages[0].lineCount}');
    Assert.equals("1/1", '${context.files[0].linesCovered}/${context.files[0].lineCount}');
    Assert.same(["1/1", "0/1"], [for (type in context.types) '${type.linesCovered}/${type.lineCount}']);
  }

  /**
   * a line counts as covered if it has covered instructions
   */
  public function testJaCoCoLineTotals()
  {
    var elements:Array<Xml> = [];
    collectElements(getJaCoCo("UntakenBranches"), elements);
    var lines:Array<Xml> = elements.filter(element -> element.nodeName == "line");
    var covered:Int = lines.count(line -> line.get("ci") != "0");
    var total:Null<Xml> = elements.find(element -> element.nodeName == "counter" && element.get("type") == "LINE" && element.parent.nodeName == "sourcefile");
    Assert.equals('$covered', total?.get("covered"));
    Assert.equals('${lines.length - covered}', total?.get("missed"));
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

  public function testOnlyCompleteCoverageIsRoundedTo100()
  {
    Assert.floatEquals(99.99, Percentage.calc(99999, 100000));
    Assert.floatEquals(100, Percentage.calc(100000, 100000));
  }

  /**
   * programs can report more than once, e.g. if code runs after the end of `main`
   */
  public function testLcovReplacesPreviousReport()
  {
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/repeated.info';
    var reporter:LcovCoverageReporter = new LcovCoverageReporter(fileName);
    for (_ in 0...2)
    {
      reporter.generateReport(makeContext("Main.hx", []));
    }
    Assert.same(["Main.hx"], lcovRecords(File.getContent(fileName), "SF"));
  }

  public function testLcovBranchesMatchLines()
  {
    for (testcase in ["UnexecutedLines", "UntakenBranches"])
    {
      var file:LcovFile = LcovFile.parse(getLcov(testcase))[0];
      Assert.isTrue(file.branches.length > 0);
      Assert.same([], file.findInconsistentBranches(), null, '$testcase: ${file.findInconsistentBranches()}');
    }
  }

  public function testCodecovNestedConditions()
  {
    Assert.equals("2/6", getCodecovLine("NestedTernary", "only one"));
  }

  /**
   * Codecov shows lines with 0 taken branches as missed
   */
  public function testCodecovLinesWithoutTakenBranches()
  {
    for (marker => expected in ["short loop" => "1/2", "long loop" => "1/2", "comprehension" => "1/2", "no matching case" => "1/3", "exception" => "1/3"])
    {
      Assert.equals(expected, getCodecovLine("UntakenBranches", marker), marker);
    }
  }

  function getCodecovLine(testcase:String, marker:String):String
  {
    var report:{coverage:DynamicAccess<DynamicAccess<Any>>} = Json.parse(ProgramRunner.getReport(testcase, "coverage", "coverage-codecov-reporter"));
    return '${report.coverage['tests/issues/testcases/$testcase.hx']['${ProgramRunner.lineOf(testcase, marker)}']}';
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

  public function testCodecovEscapesPaths()
  {
    var file:String = "C:\\library\\new\\Main.hx";
    var reporter:CodecovTestReporter = new CodecovTestReporter();
    reporter.generateReport(makeContext(file, []));

    var report:{coverage:DynamicAccess<Any>} = Json.parse(reporter.text);
    Assert.same([file], report.coverage.keys());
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

  public function testJaCoCoUnexecutedLines()
  {
    var elements:Array<Xml> = [];
    collectElements(getJaCoCo("UnexecutedLines"), elements);
    var line:Null<Xml> = elements.find(element -> element.nodeName == "line" && element.get("nr") == '${ProgramRunner.lineOf("UnexecutedLines", "never runs")}');
    Assert.notNull(line);
    Assert.equals("0", line?.get("ci"));
  }
}
