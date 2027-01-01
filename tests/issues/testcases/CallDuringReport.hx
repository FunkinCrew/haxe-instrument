package issues.testcases;

import instrument.profiler.Profiler;
import instrument.profiler.reporter.IProfilerReporter;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
import sys.thread.Lock;
import sys.thread.Thread;

class CallDuringReport
{
  static function main()
  {
    var reporter:ThreadStartingReporter = new ThreadStartingReporter();
    @:privateAccess Profiler.reporter.push(reporter);
    Profiler.endProfiler();
    @:privateAccess Profiler.reporter.remove(reporter);
    trace("finished after report: " + reporter.threadFinished.wait(5));
  }

  public static function callee()
  {
  }
}

/**
 * calls a profiled function from another thread before the report is complete
 */
class ThreadStartingReporter implements IProfilerReporter
{
  public final threadFinished:Lock = new Lock();

  public function new()
  {
  }

  public function startProfiler()
  {
  }

  public function endProfiler(summary:Array<CallSummaryData>, root:HierarchicalData)
  {
    Thread.create(() ->
    {
      CallDuringReport.callee();
      threadFinished.release();
    });
    trace("finished during report: " + threadFinished.wait(0.3));
  }

  public function enterFunction(data:CallData)
  {
  }

  public function exitFunction(data:CallData)
  {
  }
}
