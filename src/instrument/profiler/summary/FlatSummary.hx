package instrument.profiler.summary;

class FlatSummary implements ISummary
{
  var lock:Mutex;

  /**
   * calls by location and name, because there can be more than one function on a line
   */
  public var summary(default, null):Map<String, CallSummaryData>;

  public function new()
  {
    lock = new Mutex();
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
  }

  public function exitFunction(data:CallData)
  {
    var key:String = '${data.location} ${data.className}.${data.functionName}';
    lock.acquire();
    var callSummary:Null<CallSummaryData> = summary.get(key);
    if (callSummary == null)
    {
      callSummary = {
        threadId: data.threadId,
        location: data.location,
        className: data.className,
        functionName: data.functionName,
        count: 0,
        duration: 0
      };
      summary.set(key, callSummary);
    }
    callSummary.count++;
    callSummary.duration += data.endTime - data.startTime;
    lock.release();
  }
}
