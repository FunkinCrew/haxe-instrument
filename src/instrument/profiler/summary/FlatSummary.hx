package instrument.profiler.summary;

class FlatSummary implements ISummary
{
  var lock:Mutex;
  var functions:Map<String, FunctionCalls>;

  /**
   * functions of all running calls, innermost call is last
   */
  var stack:Array<FunctionCalls>;

  /**
   * finished calls by location and name, because there can be more than one function on a line.
   * duration of recursive functions only includes their outermost calls, which already contain the time of all others
   */
  public var summary(default, null):Map<String, CallSummaryData>;

  public function new()
  {
    lock = new Mutex();
    functions = new Map<String, FunctionCalls>();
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
    var key:String = '${data.location} ${data.className}.${data.functionName}';
    lock.acquire();
    var calls:Null<FunctionCalls> = functions.get(key);
    if (calls == null)
    {
      calls = {
        key: key,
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
      functions.set(key, calls);
    }
    calls.running++;
    stack.push(calls);
    lock.release();
  }

  public function exitFunction(data:CallData)
  {
    lock.acquire();
    var calls:FunctionCalls = stack.pop() ?? throw "exitFunction called without a matching enterFunction";
    if (calls.summary.count <= 0)
    {
      summary.set(calls.key, calls.summary);
    }
    calls.summary.count++;
    calls.running--;
    if (calls.running <= 0)
    {
      calls.summary.duration += data.endTime - data.startTime;
    }
    lock.release();
  }
}

private typedef FunctionCalls =
{
  var key:String;
  var running:Int;
  var summary:CallSummaryData;
}
