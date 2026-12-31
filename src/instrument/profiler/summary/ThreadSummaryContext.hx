package instrument.profiler.summary;

typedef ThreadSummaryContext =
{
  var threadId:Int;
  var itsMe:Bool;
  var flatSummary:FlatSummary;
  var hierarchicalSummary:HierarchicalSummary;

  /**
   * all calls that have not finished yet, innermost call is last
   */
  var openCalls:Array<CallData>;

  /**
   * exit of the innermost call, only gets reported with the next event, because `catch` can take it back
   */
  var lastExit:Null<CallData>;
}
