package instrument.profiler.summary;

import haxe.Timer;

/**
 * calls of a single thread, `Profiler` prevents simultaneous access
 */
class FlatSummary implements ISummary
{
  /**
   * functions by location, there can be more than one on a line
   */
  var functions:Map<String, Array<FunctionCalls>>;

  /**
   * functions of all running calls, innermost call is last
   */
  var stack:Array<FunctionCalls>;

  /**
   * calls by location and name. duration of running calls only gets added by `endProfiler`.
   * duration of recursive functions only includes their outermost calls, which already contain the time of all others
   */
  public var summary(default, null):Map<String, CallSummaryData>;

  public function new()
  {
    functions = new Map<String, Array<FunctionCalls>>();
    stack = [];
    summary = new Map<String, CallSummaryData>();
  }

  public function startProfiler()
  {
  }

  /**
   * includes the time of running calls for a report, the calls themselves can continue afterwards
   */
  public function endProfiler()
  {
    var endTime:Float = Timer.stamp();
    for (calls in stack)
    {
      var runningDuration:Float = endTime - calls.startTime;
      calls.summary.duration += runningDuration - calls.openDuration;
      calls.openDuration = runningDuration;
    }
  }

  public function enterFunction(data:CallData)
  {
    var calls:FunctionCalls = findFunction(data);
    if (calls.summary.count <= 0)
    {
      summary.set('${data.location} ${data.className}.${data.functionName}', calls.summary);
    }
    if (calls.running <= 0)
    {
      calls.startTime = data.startTime;
    }
    calls.summary.count++;
    calls.running++;
    stack.push(calls);
  }

  function findFunction(data:CallData):FunctionCalls
  {
    var sameLocation:Null<Array<FunctionCalls>> = functions.get(data.location);
    if (sameLocation == null)
    {
      sameLocation = [];
      functions.set(data.location, sameLocation);
    }
    for (calls in sameLocation)
    {
      if (calls.summary.functionName == data.functionName && calls.summary.className == data.className)
      {
        return calls;
      }
    }
    var calls:FunctionCalls = {
      running: 0,
      startTime: 0,
      openDuration: 0,
      summary: {
        threadId: data.threadId,
        location: data.location,
        className: data.className,
        functionName: data.functionName,
        count: 0,
        duration: 0
      }
    };
    sameLocation.push(calls);
    return calls;
  }

  public function exitFunction(data:CallData)
  {
    var calls:FunctionCalls = stack.pop() ?? throw "exitFunction called without a matching enterFunction";
    calls.running--;
    if (calls.running <= 0)
    {
      calls.summary.duration += data.endTime - data.startTime - calls.openDuration;
      calls.openDuration = 0;
    }
  }
}

private typedef FunctionCalls =
{
  var running:Int;

  /**
   * start of the outermost running call
   */
  var startTime:Float;

  /**
   * part of duration that belongs to a call that was still running when the last report was made
   */
  var openDuration:Float;

  var summary:CallSummaryData;
}
