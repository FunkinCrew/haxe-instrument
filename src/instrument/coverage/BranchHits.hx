package instrument.coverage;

/**
 * lists the branches of a file together with the line of the condition, loop or `switch` they belong to
 */
class BranchHits
{
  /**
   * an executed line always has a taken branch: if none of its branches ran, e.g. because a loop had no elements,
   * a `switch` no matching case or a condition threw an exception, then there is an additional one for that
   *
   * @param types all types of a file with calculated coverage statistics
   * @param fileName only includes branches located in this file
   * @param lineHits number of executions of the file's lines
   * @return branches in the order of their lines
   */
  public static function ofFile(types:Array<TypeInfo>, fileName:String, lineHits:LineHits):Array<BranchHit>
  {
    var hits:Array<BranchHit> = [
      for (type in types)
        for (field in type.fields)
          for (branches in field.branches)
            if (branches.location.locationFileName() == fileName)
              for (branch in branches.branches)
                {
                  line: branches.startLine,
                  blockId: branches.id,
                  branchId: branch.id,
                  count: branch.count
                }
    ];
    hits.sort(compare);

    var takenLines:Map<Int, Bool> = [for (hit in hits) if (hit.count > 0) hit.line => true];
    var skipped:Array<BranchHit> = [];
    for (hit in hits)
    {
      var lineCount:Int = lineHits.get(hit.line) ?? 0;
      if (lineCount <= 0 || takenLines.exists(hit.line))
      {
        continue;
      }
      takenLines.set(hit.line, true);
      // ids are unique, so the one of the block can't belong to another branch
      skipped.push({
        line: hit.line,
        blockId: hit.blockId,
        branchId: hit.blockId,
        count: lineCount
      });
    }
    hits = hits.concat(skipped);
    hits.sort(compare);
    return hits;
  }

  static function compare(a:BranchHit, b:BranchHit):Int
  {
    if (a.line != b.line)
    {
      return a.line - b.line;
    }
    if (a.blockId != b.blockId)
    {
      return a.blockId - b.blockId;
    }
    return a.branchId - b.branchId;
  }
}

typedef BranchHit =
{
  var line:Int;

  /**
   * same for all branches of a condition, loop or `switch`
   */
  var blockId:Int;

  var branchId:Int;
  var count:Int;
}
