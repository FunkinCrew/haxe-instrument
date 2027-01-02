import sys.FileSystem;
import sys.io.File;
import coverage.TestCoverage;
import coverage.TestFileSummary;
import coverage.TestReports;
import issues.fixed.TestFixedCompileIssues;
import issues.fixed.TestFixedCoverageIssues;
import issues.fixed.TestFixedProfilerIssues;
import issues.fixed.TestFixedReporterIssues;
import issues.fixed.TestFixedSetupIssues;
import profiler.TestProfiler;
import profiler.TestProfilerReporters;
import utest.ITest;
import utest.Runner;
import utest.ui.text.DiagnosticsReport;

class TestMain
{
  public static function main()
  {
    var tests:Array<() -> ITest> = [
      TestCoverage.new,
      TestFileSummary.new,
      TestReports.new,
      TestProfiler.new,
      TestProfilerReporters.new,
      TestFixedProfilerIssues.new,
      TestFixedCompileIssues.new,
      TestFixedCoverageIssues.new,
      TestFixedReporterIssues.new,
      TestFixedSetupIssues.new
    ];
    final runner:Runner = new Runner();
    runner.onComplete.add(_ ->
    {
      if (FileSystem.exists("tests/.missing-data.json"))
      {
        FileSystem.deleteFile("tests/.missing-data.json");
      }
      collectLcovData();
    });
    new DiagnosticsReport(runner);
    for (test in tests)
    {
      runner.addCase(test());
    }
    runner.run();
  }

  static function collectLcovData()
  {
    var lcovData:Array<String> = [];
    for (fileName in FileSystem.readDirectory(Sys.getCwd()))
    {
      if (~/codecov.*\.test\.json/.match(fileName))
      {
        FileSystem.deleteFile(fileName);
        continue;
      }
      if (!~/lcov.*\.test\.info/.match(fileName))
      {
        continue;
      }
      lcovData.push(File.getContent(fileName));
      FileSystem.deleteFile(fileName);
    }
    File.saveContent("lcovTest.info", lcovData.join("\n"));
  }
}
