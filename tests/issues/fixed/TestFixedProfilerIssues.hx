package issues.fixed;

import instrument.profiler.summary.CallData;
import instrument.profiler.summary.HierarchicalData;
import instrument.profiler.summary.HierarchicalSummary;
import issues.ProfilerTestCase;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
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

  public function testThreadTime()
  {
    var summary:HierarchicalSummary = new HierarchicalSummary(0);
    var durationSeconds:Float = recordCall(summary);
    summary.endProfiler();
    Assert.floatEquals(durationSeconds, summary.root.duration, 0.03);
  }

  public function testThreadTimeAfterSecondReport()
  {
    var summary:HierarchicalSummary = new HierarchicalSummary(0);
    var durationSeconds:Float = recordCall(summary);
    summary.endProfiler();
    summary.endProfiler();
    Assert.floatEquals(durationSeconds, summary.root.duration, 0.03);
  }

  public function testReportsDuringCall()
  {
    var summary:HierarchicalSummary = new HierarchicalSummary(0);
    var call:CallData = makeCall(1, "running", haxe.Timer.stamp(), -1);
    summary.enterFunction(call);
    summary.endProfiler();
    Sys.sleep(0.05);
    summary.endProfiler();
    call.endTime = haxe.Timer.stamp();
    summary.exitFunction(call);

    var childNodes:Array<HierarchicalData> = summary.root.childs ?? [];
    Assert.equals(1, childNodes.length);
    Assert.floatEquals(call.endTime - call.startTime, childNodes[0].duration, 0.001);
  }
}
