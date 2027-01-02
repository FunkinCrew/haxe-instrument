package issues;

import coverage.LcovFile;
import instrument.coverage.BranchesInfo;
import instrument.coverage.CoverageContext;
import instrument.coverage.FieldInfo;
import instrument.coverage.TypeInfo;
import instrument.coverage.reporter.CodecovCoverageReporter;
import instrument.coverage.reporter.ConsoleCoverageSummaryReporter;
import instrument.coverage.reporter.EMMACoverageReporter;
import instrument.profiler.reporter.D3FlameHierarchyReporter;
import utest.Assert;
import utest.ITest;

using Lambda;

/**
 * helpers for tests of report files and console reports
 */
class ReporterTestCase implements ITest
{
  public function new()
  {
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

  /**
   * otherwise `lcov --branch-coverage` fails with "line is hit but no branches on line have been evaluated"
   */
  function assertExecutedLinesHaveTakenBranches(testcase:String)
  {
    var file:LcovFile = LcovFile.parse(getLcov(testcase))[0];
    Assert.isTrue(file.branches.length > 0);
    for (branch in file.branches)
    {
      if ((file.lineHits[branch.line] ?? 0) > 0)
      {
        Assert.isTrue(file.branches.exists(other -> other.line == branch.line && other.taken != "-"), 'no branch was taken on line ${branch.line}');
      }
    }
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
