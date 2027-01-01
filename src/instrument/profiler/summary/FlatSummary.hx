package instrument.profiler.summary;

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
   * finished calls by location and name.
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

  public function endProfiler()
  {
  }

  public function enterFunction(data:CallData)
  {
    var calls:FunctionCalls = findFunction(data);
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
    if (calls.summary.count <= 0)
    {
      summary.set('${data.location} ${data.className}.${data.functionName}', calls.summary);
    }
    calls.summary.count++;
    calls.running--;
    if (calls.running <= 0)
    {
      calls.summary.duration += data.endTime - data.startTime;
    }
  }
}

private typedef FunctionCalls =
{
  var running:Int;
  var summary:CallSummaryData;
}
