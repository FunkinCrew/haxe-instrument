package issues.fixed;

import issues.ProfilerTestCase;
import issues.ProgramRunner;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;

class TestFixedProfilerIssues extends ProfilerTestCase
{
  public function testThreadsWaitForReport()
  {
    var testcase:String = "CallDuringReport";
    var result:ProgramResult = ProgramRunner.run(testcase, ProgramRunner.instrument("profiling", testcase));
    Assert.stringContains("finished during report: false", result.output);
    Assert.stringContains("finished after report: true", result.output);
  }
}
