package profiler.testee;

import instrument.profiler.Profiler;
import instrument.profiler.reporter.IProfilerReporter;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
import profiler.testcases.ReturnTypes;

/**
 * runs a profiled test case, fails if any of its calls has no matching exit
 */
class ProfilerTestMain
{
  public static function main()
  {
    var reporter:OpenCallsReporter = new OpenCallsReporter();
    @:privateAccess Profiler.reporter.push(reporter);

    new ReturnTypes(true).run();
    Profiler.endProfiler();

    if (reporter.callCount <= 0)
    {
      Sys.println("no calls recorded");
      Sys.exit(1);
    }
    for (name in reporter.openCalls)
    {
      Sys.println('$name has no exit');
      Sys.exit(1);
    }
  }
}

class OpenCallsReporter implements IProfilerReporter
{
  public final openCalls:Map<Int, String> = [];
  public var callCount:Int = 0;

  public function new()
  {
  }

  public function startProfiler()
  {
  }

  public function endProfiler(summary:Array<CallSummaryData>, root:HierarchicalData)
  {
  }

  public function enterFunction(data:CallData)
  {
    callCount++;
    openCalls.set(data.id, data.functionName);
  }

  public function exitFunction(data:CallData)
  {
    openCalls.remove(data.id);
  }
}
