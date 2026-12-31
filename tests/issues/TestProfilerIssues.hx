package issues;

import haxe.Json;
import instrument.profiler.reporter.data.CPUProfile.CPUProfileTwo;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.FlatSummary;
import instrument.profiler.summary.HierarchicalSummary;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

using Lambda;

class TestProfilerIssues implements ITest
{
  public function new()
  {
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

  public function testRecursiveCallsAreNotAddedTwice()
  {
    var summary:FlatSummary = new FlatSummary();
    var outer:CallData = makeCall(1, "recursive", 0, 10);
    var inner:CallData = makeCall(2, "recursive", 2, 8);
    summary.enterFunction(outer);
    summary.enterFunction(inner);
    summary.exitFunction(inner);
    summary.exitFunction(outer);

    var calls = [for (call in summary.summary) call];
    Assert.equals(1, calls.length);
    Assert.equals(2, calls[0].count);
    Assert.floatEquals(10, calls[0].duration);
  }

  public function testFunctionsOnSameLineInSummary()
  {
    var summary:FlatSummary = new FlatSummary();
    for (call in [makeCall(1, "first", 0, 1), makeCall(2, "second", 1, 2)])
    {
      summary.enterFunction(call);
      summary.exitFunction(call);
    }
    Assert.equals(2, summary.summary.count());
  }

  public function testFunctionsOnSameLineInCallTree()
  {
    var summary:HierarchicalSummary = new HierarchicalSummary(0);
    for (call in [makeCall(1, "first", 0, 1), makeCall(2, "second", 1, 2)])
    {
      summary.enterFunction(call);
      summary.exitFunction(call);
    }
    Assert.same(["first", "second"], [for (child in summary.root.childs ?? []) child.functionName]);
  }

  /**
   * the type parameter of the returned value is not known yet when the callback gets compiled
   */
  public function testCallbacksReturningUnknownTypes()
  {
    var testcase:String = "UnknownReturnType";
    var result:ProgramResult = ProgramRunner.run(testcase, ProgramRunner.instrument("profiling", testcase).concat(["-D", "profiler-console-hierarchy-reporter"]));

    var callPattern:EReg = ~/^(-*)\+ \S+: \w+\.(\S+) \d+ /;
    Assert.same([
      "------main",
      "---------callTwice",
      "------------<anon-arrow-0>",
      "---------------calculate"
    ], [for (line in result.lines) if (callPattern.match(line)) callPattern.matched(1) + callPattern.matched(2)]);
  }

  public function testCpuProfileHasNoDebugOutput()
  {
    var result:ProgramResult = ProgramRunner.run("UnknownReturnType", ProgramRunner.instrument("profiling", "UnknownReturnType").concat([
      "-D",
      'profiler-cpuprofile-reporter=${ProgramRunner.OUTPUT_FOLDER}/debug.cpuprofile'
    ]));
    Assert.equals("", result.output);
  }

  /**
   * all times in the file have to be microseconds
   */
  public function testCpuProfileTimes()
  {
    var profile:CPUProfileTwo = getCpuProfile();
    var durationMicros:Float = profile.endTime - profile.startTime;
    var sampledMicros:Float = profile.timeDeltas.fold((delta:Int, sum:Float) -> sum + delta, 0.0);
    Assert.isTrue(sampledMicros >= 50000, 'samples only take $sampledMicros');
    Assert.floatEquals(sampledMicros, durationMicros, 20000);
  }

  public function testCpuProfileScriptIds()
  {
    var scriptIds:Array<String> = [for (node in getCpuProfile().nodes) node.callFrame.scriptId];
    Assert.isTrue(scriptIds.length > 0);
    Assert.same([], scriptIds.filter(id -> !~/^\d+$/.match(id)));
  }

  function getCpuProfile():CPUProfileTwo
  {
    return Json.parse(ProgramRunner.getReport("SlowCall", "profiling", "profiler-cpuprofile-reporter"));
  }

  /**
   * @return time between creating the summary and the end of the call in seconds
   */
  function recordCall(summary:HierarchicalSummary):Float
  {
    var call:CallData = makeCall(1, "slow", haxe.Timer.stamp(), -1);
    summary.enterFunction(call);
    Sys.sleep(0.1);
    call.endTime = haxe.Timer.stamp();
    summary.exitFunction(call);
    return call.endTime - call.startTime;
  }

  function makeCall(id:Int, functionName:String, startTime:Float, endTime:Float):CallData
  {
    return {
      id: id,
      threadId: 0,
      location: "src/Main.hx:10",
      className: "Main",
      functionName: functionName,
      startTime: startTime,
      endTime: endTime
    };
  }
}
