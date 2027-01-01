package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;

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
}
