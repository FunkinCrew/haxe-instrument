package issues;

import instrument.profiler.summary.CallData;
import instrument.profiler.summary.HierarchicalSummary;
import utest.ITest;

/**
 * helpers for tests of recorded calls
 */
class ProfilerTestCase implements ITest
{
  public function new()
  {
  }

  /**
   * @return time between creating the summary and the end of the call in seconds
   */
  function recordCall(summary:HierarchicalSummary):Float
  {
    var call:CallData = makeCall(1, "slow", haxe.Timer.stamp(), -1);
    summary.enterFunction(call);
    Sys.sleep(0.1);
    call.endTime = haxe.Timer.stamp();
    summary.exitFunction(call);
    return call.endTime - call.startTime;
  }

  function makeCall(id:Int, functionName:String, startTime:Float, endTime:Float):CallData
  {
    return {
      id: id,
      threadId: 0,
      location: "src/Main.hx:10",
      className: "Main",
      functionName: functionName,
      startTime: startTime,
      endTime: endTime
    };
  }
}
