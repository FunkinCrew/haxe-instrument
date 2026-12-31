package profiler.testee;

import instrument.profiler.Profiler;
import instrument.profiler.reporter.IProfilerReporter;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
import profiler.testcases.CallTree;

/**
 * prints which functions got called by which function, and how often
 */
class CallTreeMain
{
  public static function main()
  {
    @:privateAccess Profiler.reporter.push(new CallTreeReporter());
    CallTree.run();
    Profiler.endProfiler();
  }
}

class CallTreeReporter implements IProfilerReporter
{
  public function new()
  {
  }

  public function startProfiler()
  {
  }

  public function endProfiler(summary:Array<CallSummaryData>, root:HierarchicalData)
  {
    printChildren(root, "");
  }

  function printChildren(node:HierarchicalData, indentation:String)
  {
    for (child in node.childs ?? [])
    {
      if (child.count > 0)
      {
        Sys.println('$indentation${child.functionName} ${child.count}');
        printChildren(child, indentation + "-");
      }
      else
      {
        printChildren(child, indentation);
      }
    }
  }

  public function enterFunction(data:CallData)
  {
  }

  public function exitFunction(data:CallData)
  {
  }
}
