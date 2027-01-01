package instrument.profiler.reporter;

import haxe.Json;
import haxe.io.Path;
import haxe.macro.Context;
import instrument.profiler.reporter.data.CPUProfile;
import instrument.profiler.summary.CallData;
import instrument.profiler.summary.CallSummaryData;
import instrument.profiler.summary.HierarchicalData;

class CPUProfileReporter extends FileBaseReporter implements IProfilerReporter
{
  var scriptIds:Map<String, Int>;
  var nextScriptId:Int;

  public function new(?fileName:Null<String>)
  {
    scriptIds = new Map<String, Int>();
    nextScriptId = 1;
    #if macro
    super(fileName, Context.definedValue("profiler-cpuprofile-reporter"), "profiler.cpuprofile");
    #else
    super(fileName, haxe.macro.Compiler.getDefine("profiler-cpuprofile-reporter"), "profiler.cpuprofile");
    #end
  }

  public function startProfiler()
  {
  }

  public function endProfiler(summary:Array<CallSummaryData>,
    root:HierarchicalData)
  {
    var childNodes:Null<Array<HierarchicalData>> = root.childs;
    if (childNodes == null || childNodes.length <= 1)
    {
      var profile:Null<CPUProfileTwo> = buildCPUProfileTwo(root);
      if (profile != null)
      {
        outputProfileTwo(profile);
      }
    }
    else
    {
      var name:String = fileName;
      var path:Path = new Path(fileName);
      for (child in childNodes)
      {
        fileName = Path.join([
          path.dir ?? "",
          path.file + '_${child.location}.${path.ext}'
        ]);
        var profile:Null<CPUProfileTwo> = buildCPUProfileTwo(child);
        if (profile != null)
        {
          outputProfileTwo(profile);
        }
      }
      fileName = name;
    }
  }

  function buildCPUProfileTwo(tree:HierarchicalData):Null<CPUProfileTwo>
  {
    if (tree == null)
    {
      return null;
    }

    var samples:Array<Int> = [];
    var timeDeltas:Array<Int> = [];

    var deltaSamples:Array<CPUDeltaSample> = [];

    // microseconds, like all times in the file. they don't fit into an `Int`
    var startTime:Float = Math.ffloor(tree.firstStartTime * 1000 * 1000);
    var endTime:Float = Math.ffloor(tree.lastEndTime * 1000 * 1000);

    var profile:CPUProfileTwo = {
      nodes: [],
      startTime: startTime,
      endTime: endTime,
      samples: samples,
      timeDeltas: timeDeltas
    };
    collectChildNodesTwo(tree, profile, deltaSamples);
    deltaSamples.sort((a, b) -> a.index - b.index);
    deltaSamples.push({
      id: tree.id,
      index: deltaSamples.length,
      sampleTime: tree.lastEndTime
    });

    var lastStartTime:Float = 0;
    for (sample in deltaSamples)
    {
      samples.push(sample.id);
      if (lastStartTime == 0)
      {
        lastStartTime = sample.sampleTime;
      }
      var delta:Float = sample.sampleTime - lastStartTime;
      lastStartTime = sample.sampleTime;
      timeDeltas.push(Math.floor(delta * 1000 * 1000));
    }
    return profile;
  }

  function collectChildNodesTwo(tree:HierarchicalData,
    profile:CPUProfileTwo,
    deltaSamples:Array<CPUDeltaSample>)
  {
    if (tree == null)
    {
      return;
    }
    var index:Int = tree.location.lastIndexOf(":");
    var name:String = tree.functionName;
    var url:String = "";
    var lineNum:Int = -1;
    var columnNum:Int = -1;
    var scriptId:String = "0";
    if (index > 0)
    {
      url = tree.location.substr(0, index);
      // first line is 0
      lineNum = (Std.parseInt(tree.location.substr(index + 1)) ?? throw 'no line number in location ${tree.location}') - 1;
      columnNum = 0;
      scriptId = '${getScriptId(url)}';
    }
    else
    {
      name = tree.location;
    }

    var callFrame:CPUCallFrameTwo = {
      functionName: name,
      scriptId: scriptId,
      url: url,
      lineNumber: lineNum,
      columnNumber: columnNum
    }
    var cpuNode:CPUProfileNodeTwo = {
      id: tree.id,
      callFrame: callFrame,
      hitCount: tree.count,
      children: []
    }

    var childNodes:Null<Array<HierarchicalData>> = tree.childs;
    if (childNodes != null)
    {
      cpuNode.children = childNodes.map(c -> c.id);
    }
    profile.nodes.push(cpuNode);
    for (call in tree.calls)
    {
      var parent:HierarchicalData = tree.parent ?? throw 'called function ${tree.location} has no parent';
      deltaSamples.push({
        id: tree.id,
        index: call.startIndex,
        sampleTime: call.startTime
      });
      deltaSamples.push({
        id: parent.id,
        index: call.endIndex,
        sampleTime: call.endTime
      });
    }

    if (childNodes != null)
    {
      for (child in childNodes)
      {
        collectChildNodesTwo(child, profile, deltaSamples);
      }
    }
  }

  function getScriptId(url:String):Int
  {
    var scriptId:Null<Int> = scriptIds.get(url);
    if (scriptId != null)
    {
      return scriptId;
    }
    scriptIds.set(url, nextScriptId);
    return nextScriptId++;
  }

  public function enterFunction(data:CallData)
  {
  }

  public function exitFunction(data:CallData)
  {
  }

  function outputProfileTwo(root:CPUProfileTwo)
  {
    output(Json.stringify(root, "    "));
  }
}
