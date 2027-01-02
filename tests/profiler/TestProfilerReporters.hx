package profiler;

import haxe.Json;
import instrument.profiler.reporter.CSVSummaryReporter;
import instrument.profiler.reporter.ConsoleSummaryReporter;
import instrument.profiler.reporter.data.CPUProfile.CPUProfileTwo;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import utest.ITest;

/**
 * `ExitDuringCalls` exits while `main` and `stop` are still running
 */
class TestProfilerReporters implements ITest
{
  public function new()
  {
  }

  public function testDetails()
  {
    Assert.same([
      ">>> :5: ExitDuringCalls.main",
      ">>> :11: ExitDuringCalls.finished",
      "<<< :11: ExitDuringCalls.finished",
      ">>> :15: ExitDuringCalls.stop"
    ], runWithReporter("detail"));
  }

  public function testMissingExits()
  {
    Assert.same([
      ":15: ExitDuringCalls.stop",
      ":5: ExitDuringCalls.main",
      "== missing exit calls =="
    ], sorted(runWithReporter("missing")));
  }

  public function testHierarchy()
  {
    Assert.same([
      "== Call Hierarchy ==",
      "+ <root>",
      "---+ thread-0",
      "------+ :5: ExitDuringCalls.main 1",
      "---------+ :11: ExitDuringCalls.finished 1",
      "---------+ :15: ExitDuringCalls.stop 1"
    ], runWithReporter("hierarchy"));
  }

  public function testSummary()
  {
    Assert.same([
      ":11: ExitDuringCalls.finished 1",
      ":15: ExitDuringCalls.stop 1",
      ":5: ExitDuringCalls.main 1",
      "== Call Summary =="
    ], sorted(runWithReporter("summary")));
  }

  /**
   * @return output without call ids, times and the path of the program
   */
  function runWithReporter(reporter:String):Array<String>
  {
    var testcase:String = "ExitDuringCalls";
    var result:ProgramResult = ProgramRunner.run(testcase, ProgramRunner.instrument("profiling", testcase).concat(["-D", 'profiler-console-$reporter-reporter']));
    Assert.equals(0, result.exitCode, result.output);
    return [
      for (line in result.lines)
        if (!~/^=+$/.match(line)) ~/\[\d+\] | [\d.e-]+ms$|tests\/issues\/testcases\/\w+\.hx/g.replace(line, "")
    ];
  }

  /**
   * threads are in order, each one starts with its slowest function
   */
  public function testSummaryOrder()
  {
    var csv:CsvTestReporter = new CsvTestReporter();
    csv.endProfiler(makeSummary(), new HierarchicalData(null, null));
    Assert.same([
      "thread;invocations;total time in ms;class;function;location",
      "thread-0;1;2000;Main;slow;Main.hx:2",
      "thread-0;3;500;Main;fast;Main.hx:1",
      "thread-1;2;4000;Main;other;Main.hx:3"
    ], csv.text.split("\n"));

    var console:ConsoleSummaryTestReporter = new ConsoleSummaryTestReporter();
    console.endProfiler(makeSummary(), new HierarchicalData(null, null));
    Assert.same([
      "Main.hx:2: Main.slow 1 2000ms",
      "Main.hx:1: Main.fast 3 500ms",
      "Main.hx:3: Main.other 2 4000ms"
    ], console.lines.slice(-3));
  }

  function makeSummary():Array<CallSummaryData>
  {
    return [
      {threadId: 1, location: "Main.hx:3", className: "Main", functionName: "other", count: 2, duration: 4},
      {threadId: 0, location: "Main.hx:1", className: "Main", functionName: "fast", count: 3, duration: 0.5},
      {threadId: 0, location: "Main.hx:2", className: "Main", functionName: "slow", count: 1, duration: 2}
    ];
  }

  public function testCpuProfileOfEveryThread()
  {
    var prefix:String = '${ProgramRunner.OUTPUT_FOLDER}/ThreadedCalls';
    var fileNames:Array<String> = [for (thread in 0...5) '${prefix}_thread-$thread.cpuprofile'];
    for (fileName in fileNames)
    {
      if (FileSystem.exists(fileName)) FileSystem.deleteFile(fileName);
    }
    var params:Array<String> = ["-D", 'profiler-cpuprofile-reporter=$prefix.cpuprofile'];
    var result:ProgramResult = ProgramRunner.run("ThreadedCalls", ProgramRunner.instrument("profiling", "ThreadedCalls").concat(params));
    Assert.equals(0, result.exitCode, result.output);

    Assert.same([
      "thread-0,main",
      "thread-1,<anon-arrow-0>,work",
      "thread-2,<anon-arrow-0>,work",
      "thread-3,<anon-arrow-0>,work",
      "thread-4,<anon-arrow-0>,work"
    ], [
      for (fileName in fileNames)
      {
        var profile:CPUProfileTwo = Json.parse(File.getContent(fileName));
        [for (node in profile.nodes) node.callFrame.functionName].join(",");
      }
    ]);
  }

  public function testExcludedFunctions()
  {
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/filters.csv';
    var filters:String = "['issues.testcases.ProfilerFilters'],['tests'],['issues.testcases.ProfilerFilters.excluded']";
    var result:ProgramResult = ProgramRunner.run("ProfilerFilters", [
      "--macro",
      'instrument.Instrumentation.profiling($filters)',
      "-D",
      'profiler-csv-reporter=$fileName'
    ]);
    Assert.equals(0, result.exitCode, result.output);
    Assert.same(["included", "main"], sorted([for (line in File.getContent(fileName).split("\n").slice(1)) line.split(";")[4]]));
  }

  static function sorted(values:Array<String>):Array<String>
  {
    values.sort(Reflect.compare);
    return values;
  }
}

class CsvTestReporter extends CSVSummaryReporter
{
  public var text:String = "";

  override function output(text:String)
  {
    this.text = text;
  }
}

class ConsoleSummaryTestReporter extends ConsoleSummaryReporter
{
  public final lines:Array<String> = [];

  override function output(text:String)
  {
    lines.push(text);
  }
}
