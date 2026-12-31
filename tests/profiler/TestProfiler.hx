package profiler;

import sys.FileSystem;
import sys.io.Process;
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

  public function testFinishedCallsAreReleased()
  {
    Assert.same([
      ">run: count 1, stored 0",
      "run>callee: count 100, stored 0",
      "run>throwAndCatch: count 100, stored 0",
      "throwAndCatch>callee: count 100, stored 0",
      "pending: 0"
    ], runRepeatedCalls([]));
  }

  public function testCallsAreStoredForCpuProfile()
  {
    var reportFile:String = "tests/.repeated-calls.cpuprofile";
    var lines:Array<String> = runRepeatedCalls(["-D", 'profiler-cpuprofile-reporter=$reportFile']);
    FileSystem.deleteFile(reportFile);

    Assert.contains("run>callee: count 100, stored 100", lines);
    Assert.contains("pending: 0", lines);
  }

  function runRepeatedCalls(extraParams:Array<String>):Array<String>
  {
    var params:Array<String> = [
      "npx",
      "haxe",
      "-cp",
      "src",
      "-cp",
      "tests",
      "-D",
      "instrument-quiet",
      "--macro",
      "\"instrument.Instrumentation.profiling(['profiler.testcases.RepeatedCalls'],['tests'],[])\""
    ].concat(extraParams).concat(["-main", "profiler.testee.RepeatedCallsMain", "--interp"]);

    var process:Process = new Process(params.join(" "));
    var output:String = process.stdout.readAll().toString();
    Assert.equals(0, process.exitCode());
    process.close();
    return [for (line in output.split("\n")) if (line.trim().length > 0) line.trim()];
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
