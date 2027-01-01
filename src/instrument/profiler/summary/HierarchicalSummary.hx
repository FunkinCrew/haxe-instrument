package instrument.profiler.summary;

import haxe.Timer;

/**
 * call tree of a single thread, `Profiler` prevents simultaneous access
 */
class HierarchicalSummary implements ISummary
{
  var stack:Array<HierarchicalData>;
  var startTime:Float;

  public var root(default, null):HierarchicalData;

  public function new(threadId:Int)
  {
    root = new HierarchicalData({
      id: Profiler.nextId(),
      threadId: threadId,
      location: 'thread-$threadId',
      className: 'thread-$threadId',
      functionName: "",
      // args: [],
      startTime: 0,
      endTime: 0
    }, null);
    // root.overrideClassName('thread-$threadId');
    stack = [root];
    startTime = Timer.stamp();
    root.setLastStartTime(startTime);
  }

  public function startProfiler()
  {
  }

  public function endProfiler()
  {
    var endTime:Float = Timer.stamp();
    // also contains root
    for (call in stack)
    {
      call.setEndTime(endTime);
    }
  }

  public function enterFunction(data:CallData)
  {
    var parent:HierarchicalData = stack[stack.length - 1];
    var child:HierarchicalData = parent.addChild(data);
    stack.push(child);
    child.increaseInvocations(data);
  }

  public function exitFunction(data:CallData)
  {
    var current:HierarchicalData = stack.pop() ?? throw "exitFunction called without a matching enterFunction";
    current.addDuration(data);
  }
}
