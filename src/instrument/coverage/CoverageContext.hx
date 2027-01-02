package instrument.coverage;

import haxe.Json;
import instrument.coverage.TypeInfo.TypeInfoStruct;

@:ignoreCoverage
class CoverageContext
{
  static var id:Int = 0;

  /**
   * `true` if something was logged since the last report
   */
  public static var hasNewData:Bool = false;

  // __init__ assigns the fields below before any instrumented code can run, which the null safety checker cannot see.
  // creating them with the first logged expression instead lets threads overwrite each other's
  @:nullSafety(Off) static var lock:Mutex;
  @:nullSafety(Off) public static var covered:Map<Int, Int>;
  @:nullSafety(Off) public static var coveredAttributable:Map<Int, Int>;

  public var types:Array<TypeInfo>;
  public var files:Array<FileInfo>;
  public var packages:Array<PackageInfo>;
  public var filesCovered:Int;
  public var packagesCovered:Int;
  public var typesCovered:Int;
  public var fieldCount:Int;
  public var fieldsCovered:Int;
  public var branchCount:Int;
  public var branchesCovered:Int;
  public var expressionCount:Int;
  public var expressionsCovered:Int;
  public var lineCount:Int;
  public var linesCovered:Int;

  public function new()
  {
    types = [];
    files = [];
    packages = [];
    filesCovered = 0;
    packagesCovered = 0;
    typesCovered = 0;
    fieldCount = 0;
    fieldsCovered = 0;
    branchCount = 0;
    branchesCovered = 0;
    expressionCount = 0;
    expressionsCovered = 0;
    lineCount = 0;
    linesCovered = 0;
  }

  public function addType(type:TypeInfo)
  {
    types.push(type);
  }

  public function nextId():Int
  {
    return id++;
  }

  #if macro
  var ignoredIds:Map<Int, Bool> = new Map<Int, Bool>();

  /**
   * removes expressions and branches from the coverage data, because their instrumentation isn't part of the program
   *
   * @param firstId first id to remove
   * @param lastId last id to remove
   */
  public function ignoreIds(firstId:Int, lastId:Int)
  {
    for (ignoredId in firstId...lastId + 1)
    {
      ignoredIds.set(ignoredId, true);
    }
  }

  public function applyIgnoredIds()
  {
    for (type in types)
    {
      for (field in type.fields)
      {
        field.expressions = field.expressions.filter(expression -> !ignoredIds.exists(expression.id));
        field.branches = field.branches.filter(branches -> !ignoredIds.exists(branches.id));
      }
    }
  }

  public function findFileInfo(fileName:String):FileInfo
  {
    for (file in files)
    {
      if (fileName == file.file)
      {
        return file;
      }
    }
    var file = new FileInfo(fileName, fileName);
    files.push(file);
    return file;
  }

  public function findTypeInfo(fileName:String, startLine:Int, endLine:Int):TypeInfo
  {
    var fileInfo = findFileInfo(fileName);
    for (type in fileInfo.types)
    {
      if (type.location.startsWith(fileName))
      {
        return type;
      }
    }
    var newType = new TypeInfo(nextId(), fileName, "SomeMacro", fileName + ":" + startLine, fileName, startLine, endLine);
    fileInfo.addType(newType);
    addType(newType);
    return newType;
  }

  public function findFieldInfo(fileName:String, startLine:Int, endLine:Int):FieldInfo
  {
    var typeInfo:Null<TypeInfo> = findTypeInfo(fileName, startLine, endLine);
    for (field in typeInfo.fields)
    {
      if (field.startLine <= startLine && field.endLine >= endLine)
      {
        return field;
      }
    }

    var newField = new FieldInfo(nextId(), fileName, fileName + ":" + startLine, startLine, endLine);
    typeInfo.addField(newField);
    return newField;
  }
  #end

  public static function contextFromJson():CoverageContext
  {
    var context:CoverageContext = new CoverageContext();
    var typesResource = haxe.Resource.getString(Coverage.RESOURCE_NAME);
    if (typesResource == null)
    {
      return context;
    }
    var jsonTypes:Array<TypeInfoStruct> = Json.parse(typesResource);
    for (type in jsonTypes)
    {
      context.addType(TypeInfo.fromJson(type));
    }
    return context;
  }

  public static function logBranch(logId:Int)
  {
    logExpression(logId);
  }

  /**
   * logs a branch if a value is not `null`
   *
   * @param logId id of the branch
   * @param value value to check
   * @return the unchanged value
   */
  public static function logNotNull<T>(logId:Int, value:T):T
  {
    if (value != null)
    {
      logBranch(logId);
    }
    return value;
  }

  /**
   * logs the branches of a comparison
   *
   * @param trueId id of the branch for `true`
   * @param falseId id of the branch for `false`
   * @param value result of the comparison. overloaded operators might not return a `Bool`, which counts for both branches
   * @return the unchanged result
   */
  public static function logComparison<T>(trueId:Int, falseId:Int, value:T):T
  {
    var isBool:Bool = Std.isOfType(value, Bool);
    if (!isBool || value == cast true)
    {
      logBranch(trueId);
    }
    if (!isBool || value == cast false)
    {
      logBranch(falseId);
    }
    return value;
  }

  /**
   * logs the branches of an operand of `&&` or `||`
   *
   * @param trueId id of the branch for `true`
   * @param falseId id of the branch for everything else, e.g. `null` in a `Dynamic`
   * @param value value of the operand
   * @return the unchanged value
   */
  public static function logCondition<T>(trueId:Int, falseId:Int, value:T):T
  {
    if (value == cast true)
    {
      logBranch(trueId);
    }
    else
    {
      logBranch(falseId);
    }
    return value;
  }

  public static function logExpression(logId:Int)
  {
    lock.acquire();
    #if debug_log_expression
    Sys.println(findLogId(logId));
    #end
    hasNewData = true;
    covered.set(logId, (covered.get(logId) ?? 0) + 1);
    coveredAttributable.set(logId, (coveredAttributable.get(logId) ?? 0) + 1);
    lock.release();
  }

  /**
   * @return current number of executions by id, other threads can continue logging while it's in use
   */
  public static function copyCovered():Map<Int, Int>
  {
    lock.acquire();
    var result:Map<Int, Int> = covered.copy();
    lock.release();
    return result;
  }

  /**
   * like `copyCovered`, but without everything that ran before the last `resetAttributable`
   */
  public static function copyAttributable():Map<Int, Int>
  {
    lock.acquire();
    var result:Map<Int, Int> = coveredAttributable.copy();
    lock.release();
    return result;
  }

  public static function resetAttributable()
  {
    lock.acquire();
    coveredAttributable.clear();
    lock.release();
  }

  static function __init__()
  {
    lock = new Mutex();
    covered = new Map<Int, Int>();
    coveredAttributable = new Map<Int, Int>();
  }

  #if debug_log_expression
  static function findLogId(logId:Int)
  {
    static var context:CoverageContext = contextFromJson();

    for (type in context.types)
    {
      if (type.id == logId)
      {
        return '${type.location} [$logId - Type]';
      }
      for (field in type.fields)
      {
        if (field.id == logId)
        {
          return '${field.location} [$logId - Field]';
        }
        for (expr in field.expressions)
        {
          if (expr.id == logId)
          {
            return '${expr.location} ${expr.startLine}-${expr.endLine} [$logId - Expression]';
          }
        }
        for (branch in field.branches)
        {
          if (branch.id == logId)
          {
            return '${branch.location} ${branch.startLine}-${branch.endLine} [$logId - Branch]';
          }
          for (singleBranch in branch.branches)
          {
            if (singleBranch.id == logId)
            {
              return '${singleBranch.location} ${singleBranch.startLine}-${singleBranch.endLine} [$logId - Branch]';
            }
          }
        }
      }
    }
    return '[$logId - Unknown]';
  }
  #end

  public function calcStatistic(coveredData:Map<Int, Int>)
  {
    var coverageCallback = (id:Int) -> coveredData.get(id) ?? 0;

    filesCovered = 0;
    packagesCovered = 0;
    typesCovered = 0;
    fieldCount = 0;
    fieldsCovered = 0;
    branchCount = 0;
    branchesCovered = 0;
    expressionCount = 0;
    expressionsCovered = 0;
    lineCount = 0;
    linesCovered = 0;

    for (type in types)
    {
      type.calcStatistic(coverageCallback);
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
    }
    calcFileStatistic();
    for (file in files)
    {
      lineCount += file.lineCount;
      linesCovered += file.linesCovered;
    }
    calcPackageStatistic(files);
  }

  function calcFileStatistic()
  {
    filesCovered = 0;
    var fileMap:Map<String, FileInfo> = new Map<String, FileInfo>();
    for (type in types)
    {
      var fileInfo:Null<FileInfo> = fileMap.get(type.file);
      if (fileInfo == null)
      {
        fileInfo = new FileInfo(type.file, type.pack);
        fileMap.set(type.file, fileInfo);
      }
      fileInfo.addType(type);
    }
    files = [];
    for (_ => fileInfo in fileMap)
    {
      files.push(fileInfo);
      if (fileInfo.isCovered())
      {
        filesCovered++;
      }
    }
  }

  function calcPackageStatistic(allFiles:Array<FileInfo>)
  {
    packagesCovered = 0;
    var packageMap:Map<String, PackageInfo> = new Map<String, PackageInfo>();
    for (type in types)
    {
      var packInfo:Null<PackageInfo> = packageMap.get(type.pack);
      if (packInfo == null)
      {
        packInfo = new PackageInfo(type.pack, allFiles);
        packageMap.set(type.pack, packInfo);
      }
      packInfo.addType(type);
    }
    packages = [];
    for (_ => packInfo in packageMap)
    {
      packages.push(packInfo);
      if (packInfo.isCovered())
      {
        packagesCovered++;
      }
    }
  }

  public function sort()
  {
    types.sort(sortTypeInfo);
    for (type in types)
    {
      sortFields(type);
    }
  }

  public function sortFields(type:TypeInfo)
  {
    type.fields.sort(sortFieldInfo);
    for (field in type.fields)
    {
      sortExpressions(field);
      sortBranches(field);
    }
  }

  public function sortExpressions(field:FieldInfo)
  {
    field.expressions.sort(sortExpressionInfo);
  }

  public function sortBranches(field:FieldInfo)
  {
    field.branches.sort(sortBranchesInfo);
    for (branches in field.branches)
    {
      sortBranchs(branches);
    }
  }

  public function sortBranchs(branches:BranchesInfo)
  {
    branches.branches.sort(sortBranchInfo);
  }

  function sortTypeInfo(a:TypeInfo, b:TypeInfo):Int
  {
    if (a.file < b.file)
    {
      return -1;
    }
    if (a.file > b.file)
    {
      return 1;
    }
    if (a.name < b.name)
    {
      return -1;
    }
    if (a.name > b.name)
    {
      return 1;
    }
    return 0;
  }

  function sortFieldInfo(a:FieldInfo, b:FieldInfo):Int
  {
    if (a.name < b.name)
    {
      return -1;
    }
    if (a.name > b.name)
    {
      return 1;
    }
    return 0;
  }

  function sortExpressionInfo(a:ExpressionInfo, b:ExpressionInfo):Int
  {
    if (a.startLine < b.startLine)
    {
      return -1;
    }
    if (a.startLine > b.startLine)
    {
      return 1;
    }
    return 0;
  }

  function sortBranchesInfo(a:BranchesInfo, b:BranchesInfo):Int
  {
    if (a.location < b.location)
    {
      return -1;
    }
    if (a.location > b.location)
    {
      return 1;
    }
    return 0;
  }

  function sortBranchInfo(a:BranchInfo, b:BranchInfo):Int
  {
    if (a.location < b.location)
    {
      return -1;
    }
    if (a.location > b.location)
    {
      return 1;
    }
    return 0;
  }
}
