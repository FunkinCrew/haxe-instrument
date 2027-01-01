package issues.fixed;

import instrument.profiler.summary.CallData;
import instrument.profiler.summary.FlatSummary;
import instrument.profiler.summary.HierarchicalData;
import instrument.profiler.summary.HierarchicalSummary;
import issues.ProfilerTestCase;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import sys.io.File;
import utest.Assert;

using Lambda;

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

  public function testSummaryOfRunningCalls()
  {
    var calls:Map<String, Array<String>> = [
      for (line in ProgramRunner.getReport("ExitDuringCalls", "profiling", "profiler-csv-reporter").split("\n").slice(1))
      {
        var columns:Array<String> = line.split(";");
        columns[4] => columns;
      }
    ];
    for (name in ["main", "stop"])
    {
      var columns:Array<String> = calls.get(name) ?? ["", "0", "0"];
      Assert.equals("1", columns[1], 'invocations of $name');
      Assert.isTrue(Std.parseFloat(columns[2]) >= 90, '$name only takes ${columns[2]} ms');
    }
    Assert.isTrue(calls.exists("finished"));
  }

  public function testSummaryReportsDuringRecursiveCall()
  {
    var summary:FlatSummary = new FlatSummary();
    var outer:CallData = makeCall(1, "recursive", haxe.Timer.stamp(), -1);
    var inner:CallData = makeCall(2, "recursive", outer.startTime, -1);
    summary.enterFunction(outer);
    summary.enterFunction(inner);
    Sys.sleep(0.05);
    summary.endProfiler();
    var calls = [for (call in summary.summary) call];
    Assert.equals(1, calls.length);
    Assert.equals(2, calls[0].count);
    Assert.floatEquals(0.05, calls[0].duration, 0.03);

    inner.endTime = haxe.Timer.stamp();
    summary.exitFunction(inner);
    summary.endProfiler();
    outer.endTime = haxe.Timer.stamp();
    summary.exitFunction(outer);
    Assert.floatEquals(outer.endTime - outer.startTime, calls[0].duration, 0.001);
  }

  /**
   * looking for the types of returned values must not double the work with every level
   */
  public function testCompileTimeOfNestedCallbacks()
  {
    var levels:Int = 10;
    var result:ProgramResult = ProgramRunner.run("NestedCallbacks", ProgramRunner.instrument("profiling", "NestedCallbacks"));
    Assert.equals(0, result.exitCode, result.output);
    var count:Int = result.lines.filter(line -> line == "typed").length;
    Assert.isTrue(count >= 1 && count <= levels * levels, 'typed $count times');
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
   * every thread has to record all of its calls
   */
  public function testPythonThreads()
  {
    var folder:String = ProgramRunner.OUTPUT_FOLDER;
    var build:ProgramResult = ProgramRunner.compile(ProgramRunner.instrument("profiling", "ThreadedCalls").concat([
      "-D",
      'profiler-csv-reporter=$folder/python.csv',
      "-main",
      '${ProgramRunner.PACKAGE}.ThreadedCalls',
      "--python",
      '$folder/threads.py'
    ]));
    Assert.equals(0, build.exitCode, build.output);
    var result:ProgramResult = ProgramRunner.execute([Sys.systemName() == "Windows" ? "python" : "python3", '$folder/threads.py']);
    Assert.equals(0, result.exitCode, result.output);

    var calls:Array<String> = [
      for (line in File.getContent('$folder/python.csv').split("\n"))
      {
        var columns:Array<String> = line.split(";");
        if (columns[4] == "work") columns[1];
      }
    ];
    Assert.same(["500", "500", "500", "500"], calls);
  }
}
