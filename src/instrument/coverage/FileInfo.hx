package instrument.coverage;

class FileInfo
{
  public var file:String;
  public var pack:String;
  public var types:Array<TypeInfo>;
  public var typesCovered:Int;
  public var fieldCount:Int;
  public var fieldsCovered:Int;
  public var branchCount:Int;
  public var branchesCovered:Int;
  public var expressionCount:Int;
  public var expressionsCovered:Int;

  /**
   * lines with more than one function or type only count once
   */
  public var lineCount(get, never):Int;

  public var linesCovered(get, never):Int;

  var lineHits:Null<LineHits>;

  public function new(file:String, pack:String)
  {
    this.file = file;
    this.pack = pack;
    typesCovered = 0;
    fieldCount = 0;
    fieldsCovered = 0;
    branchCount = 0;
    branchesCovered = 0;
    expressionCount = 0;
    expressionsCovered = 0;
    lineHits = null;
    types = [];
  }

  public function addType(type:TypeInfo)
  {
    types.push(type);
    if (type.isCovered())
    {
      typesCovered++;
    }
    fieldCount += type.fields.length;
    fieldsCovered += type.fieldsCovered;
    branchCount += type.branchCount;
    branchesCovered += type.branchesCovered;
    expressionCount += type.expressionCount;
    expressionsCovered += type.expressionsCovered;
    lineHits = null;
  }

  function get_lineCount():Int
  {
    return getLineHits().lines.length;
  }

  function get_linesCovered():Int
  {
    return getLineHits().countCovered();
  }

  function getLineHits():LineHits
  {
    var hits:LineHits = lineHits ?? LineHits.ofFile(types, file);
    lineHits = hits;
    return hits;
  }

  public function isCovered():Bool
  {
    return typesCovered > 0;
  }
}
