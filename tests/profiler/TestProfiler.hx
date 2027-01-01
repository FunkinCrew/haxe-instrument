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
    ], runAndGetOutput("RepeatedCalls", []));
  }

  public function testCallsAreStoredForCpuProfile()
  {
    var reportFile:String = "tests/.repeated-calls.cpuprofile";
    var lines:Array<String> = runAndGetOutput("RepeatedCalls", ["-D", 'profiler-cpuprofile-reporter=$reportFile']);
    FileSystem.deleteFile(reportFile);

    Assert.contains("run>callee: count 100, stored 100", lines);
    Assert.contains("pending: 0", lines);
  }

  public function testCallTree()
  {
    assertCallTree([]);
  }

  public function testCallTreeWithCoverage()
  {
    assertCallTree(["--macro", "\"instrument.Instrumentation.coverage(['profiler.testcases.CallTree'],['tests'],[])\""]);
  }

  function assertCallTree(extraParams:Array<String>)
  {
    Assert.same([
      "run 1",
      "-catchFromInner 1",
      "--passThrough 1",
      "---throwing 1",
      "--after 2",
      "-catchTwice 1",
      "--passThrough 2",
      "---throwing 2",
      "-rethrow 1",
      "--passThrough 1",
      "---throwing 1",
      "--after 1",
      "-switchWithoutDefault 1",
      "-switchAllCases 1",
      "-arrows 1",
      "--callback 3",
      "---<anon-arrow-0> 1",
      "----arrowBody 1",
      "---<anon-arrow-1> 1",
      "----arrowBody 1",
      "----after 1",
      "---<anon-arrow-2> 1",
      "-inlineFunctions 1",
      "--localInline 1",
      "--toNumber 1",
      "--check 1",
      "--after 1",
      "-after 1"
    ], runAndGetOutput("CallTree", extraParams));
  }

  function runAndGetOutput(testcase:String, extraParams:Array<String>):Array<String>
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
      '"instrument.Instrumentation.profiling([\'profiler.testcases.$testcase\'],[\'tests\'],[])"'
    ].concat(extraParams).concat(["-main", 'profiler.testee.${testcase}Main', "--interp"]);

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
