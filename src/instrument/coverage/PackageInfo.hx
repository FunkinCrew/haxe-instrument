package instrument.coverage;

using Lambda;

class PackageInfo
{
  public var pack:String;
  public var files:Array<FileInfo>;
  public var filesCovered:Int;
  public var types:Array<TypeInfo>;
  public var typesCovered:Int;
  public var fieldCount:Int;
  public var fieldsCovered:Int;
  public var branchCount:Int;
  public var branchesCovered:Int;
  public var expressionCount:Int;
  public var expressionsCovered:Int;
  public var lineCount(get, never):Int;
  public var linesCovered(get, never):Int;

  /**
   * files by name, without types of other packages
   */
  final ownFiles:Map<String, FileInfo>;

  public function new(pack:String, allFiles:Array<FileInfo>)
  {
    this.pack = pack;

    filesCovered = 0;
    typesCovered = 0;
    fieldCount = 0;
    fieldsCovered = 0;
    branchCount = 0;
    branchesCovered = 0;
    expressionCount = 0;
    expressionsCovered = 0;
    ownFiles = new Map<String, FileInfo>();
    types = [];
    files = allFiles.filter(f -> f.pack == pack);
    for (file in files)
    {
      if (file.isCovered())
      {
        filesCovered++;
      }
    }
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

    var fileInfo:FileInfo = ownFiles.get(type.file) ?? new FileInfo(type.file, pack);
    ownFiles.set(type.file, fileInfo);
    fileInfo.addType(type);
  }

  function get_lineCount():Int
  {
    return ownFiles.fold((file:FileInfo, sum:Int) -> sum + file.lineCount, 0);
  }

  function get_linesCovered():Int
  {
    return ownFiles.fold((file:FileInfo, sum:Int) -> sum + file.linesCovered, 0);
  }

  public function isCovered():Bool
  {
    return typesCovered > 0;
  }
}
