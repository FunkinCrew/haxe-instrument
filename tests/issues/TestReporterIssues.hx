package issues;

import coverage.TestFileSummary.FileSummaryTestReporter;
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

}
