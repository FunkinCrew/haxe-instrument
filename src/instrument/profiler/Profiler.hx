package instrument.profiler;

import haxe.Exception;
import haxe.Timer;
import instrument.profiler.reporter.IProfilerReporter;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.FlatSummary;
import instrument.profiler.summary.HierarchicalSummary;
import instrument.profiler.summary.ThreadSummaryContext;
#if instrument_profiler
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;
#end

@:ignoreProfiler
@:expose
class Profiler
{
  static var profilerId:Null<Int>;

  /**
   * `true` if a function was called since the last report
   */
  public static var hasNewData(default, null):Bool = false;

  // __init__ assigns the fields below before any instrumented code can run, which the null safety checker cannot see.
  // initializing them here instead would run too late for code called from static initializers of other types.
  @:nullSafety(Off) static var lock:Mutex;
  @:nullSafety(Off) static var reporter:Array<IProfilerReporter>;
  @:nullSafety(Off) static var currentContext:Tls<ThreadSummaryContext>;

  /**
   * contexts of all threads, also of finished ones, because reports list every thread
   */
  @:nullSafety(Off) static var threadContexts:Array<ThreadSummaryContext>;

  static function getThreadContext():ThreadSummaryContext
  {
    #if python
    // throws in threads that haven't set a value yet
    var context:Null<ThreadSummaryContext> = try currentContext.value catch (e:Exception) null;
    #else
    var context:Null<ThreadSummaryContext> = currentContext.value;
    #end
    if (context != null)
    {
      return context;
    }

    lock.acquire();
    var threadId:Int = threadContexts.length;
    context = {
      threadId: threadId,
      itsMe: false,
      flatSummary: new FlatSummary(),
      hierarchicalSummary: new HierarchicalSummary(threadId),
      openCalls: [],
      lastExit: null
    };
    threadContexts.push(context);
    lock.release();

    currentContext.value = context;
    return context;
  }

  public static function enterFunction(location:String, className:String, functionName:String, argNames:Null<Array<String>>):Int
  {
    var context:ThreadSummaryContext = getThreadContext();
    if (context == null)
    {
      return -1;
    }
    if (context.itsMe)
    {
      return -1;
    }
    context.itsMe = true;
    lock.acquire();
    hasNewData = true;
    var newId:Int = nextId();
    var data:CallData = {
      id: newId,
      threadId: context.threadId,
      location: location,
      className: className,
      functionName: functionName,
      // args: argNames,
      startTime: Timer.stamp(),
      endTime: -1
    };

    commitLastCallData(context);

    context.openCalls.push(data);

    for (s in [context.flatSummary, context.hierarchicalSummary])
    {
      s.enterFunction(data);
    }
    for (r in reporter)
    {
      r.enterFunction(data);
    }
    context.itsMe = false;
    lock.release();

    return newId;
  }

  public static function exitFunction(id:Int)
  {
    var context:ThreadSummaryContext = getThreadContext();
    if (context == null)
    {
      return;
    }
    if (context.itsMe)
    {
      return;
    }
    context.itsMe = true;
    lock.acquire();
    var endTime:Float = Timer.stamp();
    commitLastCallData(context);
    var data:Null<CallData> = closeInnerCalls(context, id, endTime);
    if (data != null)
    {
      data.endTime = endTime;
      context.lastExit = data;
    }
    lock.release();
    context.itsMe = false;
  }

  /**
   * has to be called when a function catches an exception
   *
   * @param id id of the function's recorded entry
   */
  public static function cancelExitFunction(id:Int)
  {
    var context:ThreadSummaryContext = getThreadContext();
    if (context == null)
    {
      return;
    }
    if (context.itsMe)
    {
      return;
    }
    context.itsMe = true;
    lock.acquire();

    if (context.lastExit?.id == id)
    {
      // thrown by the same function that catches it, so the function continues
      context.lastExit = null;
    }
    else
    {
      commitLastCallData(context);
      closeInnerCalls(context, id, Timer.stamp());
    }
    lock.release();
    context.itsMe = false;
  }

  /**
   * closes all calls made by a call, that are still open because an exception ended them
   *
   * @param context context of the current thread
   * @param id id of the call to keep open
   * @param endTime end time for closed calls
   * @return call with given id, or `null` if it's not open
   */
  static function closeInnerCalls(context:ThreadSummaryContext, id:Int, endTime:Float):Null<CallData>
  {
    var openCalls:Array<CallData> = context.openCalls;
    var index:Int = openCalls.length - 1;
    while (index >= 0 && openCalls[index].id != id)
    {
      index--;
    }
    if (index < 0)
    {
      return null;
    }
    while (openCalls.length > index + 1)
    {
      openCalls[openCalls.length - 1].endTime = endTime;
      closeInnermostCall(context);
    }
    return openCalls[index];
  }

  public static function endProfiler()
  {
    #if instrument_profiler
    var context:ThreadSummaryContext = getThreadContext();
    if (context == null)
    {
      return;
    }
    if (context.itsMe)
    {
      return;
    }
    context.itsMe = true;
    // other threads have to wait until the report is complete
    lock.acquire();
    hasNewData = false;
    try
    {
      reportAll();
    }
    catch (e:Exception)
    {
      lock.release();
      context.itsMe = false;
      throw e;
    }
    lock.release();
    context.itsMe = false;
    #end
  }

  #if instrument_profiler
  static function reportAll()
  {
    for (ctx in threadContexts)
    {
      commitLastCallData(ctx);
      for (s in [ctx.flatSummary, ctx.hierarchicalSummary])
      {
        s.endProfiler();
      }
    }

    var summary:Array<CallSummaryData> = [];
    var root:HierarchicalData = new HierarchicalData(null, null);
    var duration:Float = 0;
    for (ctx in threadContexts)
    {
      root.addChildNode(ctx.hierarchicalSummary.root);
      duration += ctx.hierarchicalSummary.root.duration;
      for (key => value in ctx.flatSummary.summary)
      {
        summary.push(value);
      }
    }
    root.setDuration(duration);

    for (r in reporter)
    {
      r.endProfiler(summary, root);
    }
  }
  #end

  static function commitLastCallData(context:ThreadSummaryContext)
  {
    if (context.lastExit == null)
    {
      return;
    }
    context.lastExit = null;
    closeInnermostCall(context);
  }

  static function closeInnermostCall(context:ThreadSummaryContext)
  {
    var data:CallData = context.openCalls.pop() ?? throw "no open call to close";
    for (s in [context.flatSummary, context.hierarchicalSummary])
    {
      s.exitFunction(data);
    }
    for (r in reporter)
    {
      r.exitFunction(data);
    }
  }

  public static function nextId():Int
  {
    if (profilerId == null)
    {
      profilerId = 1;
    }
    var next:Int = @:nullSafety(Off) profilerId++;
    return next;
  }

  static function __init__()
  {
    lock = new Mutex();
    lock.acquire();

    currentContext = new Tls<ThreadSummaryContext>();
    threadContexts = [];

    reporter = [];

    #if profiler_console_detail_reporter
    reporter.push(new instrument.profiler.reporter.ConsoleDetailReporter());
    #end

    #if profiler_console_missing_reporter
    reporter.push(new instrument.profiler.reporter.ConsoleMissedExitReporter());
    #end

    #if profiler_console_summary_reporter
    reporter.push(new instrument.profiler.reporter.ConsoleSummaryReporter());
    #end

    #if profiler_console_hierarchy_reporter
    reporter.push(new instrument.profiler.reporter.ConsoleHierarchyReporter());
    #end

    #if profiler_csv_reporter
    reporter.push(new instrument.profiler.reporter.CSVSummaryReporter());
    #end

    #if profiler_d3_reporter
    reporter.push(new instrument.profiler.reporter.D3FlameHierarchyReporter());
    #end

    #if profiler_cpuprofile_reporter
    reporter.push(new instrument.profiler.reporter.CPUProfileReporter());
    #end

    for (r in reporter)
    {
      r.startProfiler();
    }
    lock.release();
  }
}
