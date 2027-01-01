package instrument.profiler.summary;

class HierarchicalData
{
  /**
   * number of recorded starts and ends of calls
   */
  static var eventCount:Int = 0;

  public var id(default, null):Int;
  public var location(default, null):String;
  public var className(default, null):String;
  public var functionName(default, null):String;
  public var parent(default, null):Null<HierarchicalData>;
  public var childs(default, null):Null<Array<HierarchicalData>>;

  /**
   * start and end times of every single call, stays empty without `-D profiler-cpuprofile-reporter`,
   * because it keeps growing for as long as the program runs
   */
  public var calls(default, null):Array<HierarchyCallData>;

  public var count(default, null):Int;
  public var duration(default, null):Float;
  public var lastStartTime(default, null):Float;
  public var firstStartTime(get, null):Float;
  public var lastEndTime(get, null):Float;

  /**
   * part of duration that belongs to a call that was still running when the last report was made
   */
  var openDuration:Float;

  public function new(data:Null<CallData>, parent:Null<HierarchicalData>)
  {
    calls = [];
    this.parent = parent;
    if (data == null)
    {
      data = {
        id: Profiler.nextId(),
        threadId: -1,
        location: "<root>",
        className: "<root>",
        functionName: "",
        // args: [],
        startTime: 0,
        endTime: 0
      };
    }
    id = data.id;
    location = data.location;
    className = data.className;
    functionName = data.functionName;
    lastStartTime = data.startTime;
    firstStartTime = data.startTime;
    lastEndTime = data.endTime;
    count = 0;
    duration = 0;
    openDuration = 0;
  }

  public function overrideClassName(name:String)
  {
    className = name;
  }

  public function increaseInvocations(data:CallData)
  {
    #if profiler_cpuprofile_reporter
    calls.push({
      startTime: data.startTime,
      endTime: data.endTime,
      startIndex: eventCount,
      endIndex: -1
    });
    eventCount++;
    #end
    if (count <= 0)
    {
      firstStartTime = data.startTime;
    }
    lastStartTime = data.startTime;
    lastEndTime = data.endTime;
    count++;
  }

  public function addDuration(data:CallData)
  {
    duration += data.endTime - data.startTime - openDuration;
    openDuration = 0;
    endLastCall(data.endTime);
  }

  function endLastCall(endTime:Float)
  {
    if (calls.length > 0)
    {
      var call:HierarchyCallData = calls[calls.length - 1];
      call.endTime = endTime;
      call.endIndex = eventCount;
      eventCount++;
    }
    lastEndTime = endTime;
  }

  public function setLastStartTime(startTime:Float)
  {
    lastStartTime = startTime;
  }

  /**
   * includes the time of a running call for a report, the call itself can continue afterwards
   */
  public function setEndTime(endTime:Float)
  {
    var runningDuration:Float = endTime - lastStartTime;
    duration += runningDuration - openDuration;
    openDuration = runningDuration;
    endLastCall(endTime);
  }

  public function get_firstStartTime():Float
  {
    if (count <= 0)
    {
      var childNodes:Null<Array<HierarchicalData>> = childs;
      if (childNodes == null || childNodes.length <= 0)
      {
        return 0;
      }
      return childNodes[0].firstStartTime;
    }
    return firstStartTime;
  }

  public function get_lastEndTime():Float
  {
    if (count <= 0)
    {
      var childNodes:Null<Array<HierarchicalData>> = childs;
      if (childNodes == null || childNodes.length <= 0)
      {
        return 0;
      }
      var val:Float = childNodes[childNodes.length - 1].lastEndTime;
      if (val < 0)
      {
        val = lastEndTime;
      }
      return val;
    }
    return lastEndTime;
  }

  public function setDuration(duration:Float)
  {
    this.duration = duration;
  }

  public function addChild(data:CallData):HierarchicalData
  {
    var childNodes:Null<Array<HierarchicalData>> = childs;
    if (childNodes == null)
    {
      var child:HierarchicalData = new HierarchicalData(data, this);
      childs = [child];
      return child;
    }
    for (child in childNodes)
    {
      // there can be more than one function on a line
      if (child.location == data.location && child.functionName == data.functionName && child.className == data.className)
      {
        return child;
      }
    }
    var child:HierarchicalData = new HierarchicalData(data, this);
    childNodes.push(child);
    return child;
  }

  public function addChildNode(node:HierarchicalData)
  {
    node.parent = this;
    var childNodes:Null<Array<HierarchicalData>> = childs;
    if (childNodes == null)
    {
      childs = [node];
      return;
    }
    childNodes.push(node);
  }

  public function getTotalHitCount():Int
  {
    var hits:Int = count;
    var childNodes:Null<Array<HierarchicalData>> = childs;
    if (childNodes == null)
    {
      return hits;
    }
    for (child in childNodes)
    {
      hits += child.getTotalHitCount();
    }
    return hits;
  }
}

typedef HierarchyCallData =
{
  var startTime:Float;
  var endTime:Float;

  /**
   * position in the order of all starts and ends, because more than one can have the same time
   */
  var startIndex:Int;
  var endIndex:Int;
}
