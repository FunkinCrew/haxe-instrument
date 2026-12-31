package profiler.testee;

import instrument.profiler.Profiler;
import instrument.profiler.reporter.IProfilerReporter;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
import profiler.testcases.RepeatedCalls;

/**
 * prints what the profiler recorded, and how much of it is still in memory
 */
class RepeatedCallsMain
{
  public static function main()
  {
    @:privateAccess Profiler.reporter.push(new TreeReporter());
    RepeatedCalls.run();
    Profiler.endProfiler();
    for (context in @:privateAccess Profiler.threadContexts)
    {
      Sys.println("pending: " + context.openCalls.length);
    }
  }
}

class TreeReporter implements IProfilerReporter
{
  public function new()
  {
  }

  public function startProfiler()
  {
  }

  public function endProfiler(summary:Array<CallSummaryData>, root:HierarchicalData)
  {
    printNode(root);
  }

  function printNode(node:HierarchicalData)
  {
    if (node.count > 0)
    {
      Sys.println('${node.parent?.functionName}>${node.functionName}: count ${node.count}, stored ${node.calls.length}');
      if (node.firstStartTime <= 0 || node.lastEndTime < node.firstStartTime)
      {
        Sys.println("invalid times");
      }
    }
    for (child in node.childs ?? [])
    {
      printNode(child);
    }
  }

  public function enterFunction(data:CallData)
  {
  }

  public function exitFunction(data:CallData)
  {
  }
}
