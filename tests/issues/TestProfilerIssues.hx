package issues;

import haxe.Json;
import instrument.profiler.reporter.data.CPUProfile.CPUProfileTwo;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.FlatSummary;
import instrument.profiler.summary.HierarchicalSummary;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;

using Lambda;

class TestProfilerIssues extends ProfilerTestCase
{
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
}
