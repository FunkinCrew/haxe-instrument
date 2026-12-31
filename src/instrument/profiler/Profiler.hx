package instrument.profiler;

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
  static var completed:Bool = false;

  // __init__ assigns the fields below before any instrumented code can run, which the null safety checker cannot see.
  // initializing them here instead would run too late for code called from static initializers of other types.
  @:nullSafety(Off) static var pendingCalls:Map<String, CallData>;
  @:nullSafety(Off) static var lock:Mutex;
  @:nullSafety(Off) static var reporter:Array<IProfilerReporter>;
  @:nullSafety(Off) static var threads:Array<Thread>;
  @:nullSafety(Off) static var threadContexts:Map<Int, ThreadSummaryContext>;
  @:nullSafety(Off) static var lastExits:Map<Int, CallData>;

  static function getThreadContext():ThreadSummaryContext
  {
    lock.acquire();

    var threadId:Int = determineThreadId();
    var context:Null<ThreadSummaryContext> = threadContexts.get(threadId);
    if (context == null)
    {
      context = {
        threadId: threadId,
        itsMe: false,
        flatSummary: new FlatSummary(),
        hierarchicalSummary: new HierarchicalSummary(threadId)
      };
      threadContexts.set(threadId, context);
    }

    lock.release();

    return context;
  }

  static function determineThreadId():Int
  {
    #if eval
    return eval.vm.NativeThread.self().id();
    #else
    var currentThread:Thread = Thread.current();
    var index:Int = 0;
    for (index in 0...threads.length)
    {
      var thread:Thread = threads[index];
      if (thread == currentThread)
      {
        return index;
      }
    }
    threads.push(currentThread);
    return threads.length - 1;
    #end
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

    if (completed)
    {
      return -1;
    }
    lock.acquire();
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

    pendingCalls.set('$newId', data);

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
    if (completed)
    {
      return;
    }
    context.itsMe = true;
    lock.acquire();
    var data:Null<CallData> = pendingCalls.get('$id');
    if (data == null)
    {
      context.itsMe = false;
      lock.release();
      return;
    }
    data.endTime = Timer.stamp();
    commitLastCallData(context);
    lastExits.set(context.threadId, data);
    lock.release();
    context.itsMe = false;
  }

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
    if (completed)
    {
      return;
    }
    context.itsMe = true;
    lock.acquire();

    var lastCalldata:Null<CallData> = lastExits.get(context.threadId);
    if (lastCalldata == null)
    {
      lock.release();
      context.itsMe = false;
      return;
    }
    if (lastCalldata.id == id)
    {
      lastExits.remove(context.threadId);
      context.itsMe = false;
      lock.release();
      return;
    }
    commitLastCallData(context);
    lock.release();
    context.itsMe = false;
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
    completed = true;

    for (threadId => ctx in threadContexts)
    {
      ctx.itsMe = true;
      commitLastCallData(ctx);
      for (s in [ctx.flatSummary, ctx.hierarchicalSummary])
      {
        s.endProfiler();
      }
    }

    var summary:Array<CallSummaryData> = [];
    var root:HierarchicalData = new HierarchicalData(null, null);
    var duration:Float = 0;
    for (_ => ctx in threadContexts)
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
    for (_ => ctx in threadContexts)
    {
      ctx.itsMe = false;
    }
    completed = false;
    #end
  }

  static function commitLastCallData(context:ThreadSummaryContext)
  {
    var lastCalldata:Null<CallData> = lastExits.get(context.threadId);
    if (lastCalldata == null)
    {
      return;
    }
    pendingCalls.remove('$lastCalldata.id');
    for (s in [context.flatSummary, context.hierarchicalSummary])
    {
      s.exitFunction(lastCalldata);
    }
    for (r in reporter)
    {
      r.exitFunction(lastCalldata);
    }
    lastExits.remove(context.threadId);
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
    completed = false;
    lock = new Mutex();
    lock.acquire();

    threads = [];
    threadContexts = new Map<Int, ThreadSummaryContext>();
    pendingCalls = new Map<String, CallData>();
    lastExits = new Map<Int, CallData>();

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
