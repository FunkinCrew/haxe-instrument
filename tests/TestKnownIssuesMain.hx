import issues.TestCompileIssues;
import issues.TestCoverageIssues;
import issues.TestProfilerIssues;
import issues.TestReporterIssues;
import issues.TestSetupIssues;
import utest.ITest;
import utest.Runner;
import utest.ui.text.DiagnosticsReport;

/**
 * runs the tests for bugs that are not fixed yet
 */
class TestKnownIssuesMain
{
  public static function main()
  {
    var tests:Array<() -> ITest> = [
      TestCompileIssues.new,
      TestCoverageIssues.new,
      TestProfilerIssues.new,
      TestReporterIssues.new,
      TestSetupIssues.new
    ];
    final runner:Runner = new Runner();
    new DiagnosticsReport(runner);
    for (test in tests)
    {
      runner.addCase(test());
    }
    runner.run();
  }
}
