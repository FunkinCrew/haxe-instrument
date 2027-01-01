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
import issues.ReporterTestCase;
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
}
