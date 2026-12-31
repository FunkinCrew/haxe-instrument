package profiler;

import utest.Assert;
import utest.ITest;

class TestProfiler implements ITest
{
  public function new()
  {
  }

  public function testReturnTypes()
  {
    runTestee([]);
  }

  public function testReturnTypesWithCoverage()
  {
    runTestee(["--macro", "instrument.Instrumentation.coverage(['profiler.testcases'],['tests'],[])"]);
  }

  function runTestee(extraParams:Array<String>)
  {
    var params:Array<String> = [
      "haxe",
      "-cp",
      "src",
      "-cp",
      "tests",
      "--macro",
      "instrument.Instrumentation.profiling(['profiler.testcases'],['tests'],[])"
    ].concat(extraParams).concat(["-main", "profiler.testee.ProfilerTestMain", "--interp"]);

    Sys.println(params.join(" "));
    Assert.equals(0, Sys.command("npx", params));
  }
}
