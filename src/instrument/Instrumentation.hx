package instrument;

#if (haxe_ver < 4.3)
#error "instrument requires Haxe 4.3.0 or higher"
#end
import haxe.CallStack;
import haxe.extern.EitherType;
import haxe.io.Path;
#if (sys || nodejs)
import sys.FileSystem;
import sys.io.File;
#end
#if macro
import haxe.Exception;
import haxe.display.Position.Location;
import haxe.macro.CompilationServer;
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.MacroStringTools;
import haxe.macro.PositionTools;
import haxe.macro.Type;
import instrument.coverage.BranchInfo;
import instrument.coverage.BranchesInfo;
import instrument.coverage.CoverageContext;
import instrument.coverage.ExpressionInfo;
import instrument.coverage.FieldInfo;
import instrument.coverage.TypeInfo;

using Lambda;
using haxe.macro.ExprTools;
using haxe.macro.TypedExprTools;
using instrument.InstrumentationType;
#end

#if macro
private typedef OriginalCall =
{
  var call:Expr;

  /**
   * range of coverage ids that belong to the instrumented arguments
   */
  var firstId:Int;
  var lastId:Int;
}
#end

typedef IncludeExcludeFolders = Null<EitherType<String, Array<String>>>;

@:ignoreProfiler
class Instrumentation
{
  static inline final NULLSAFETY_META = ":nullSafety";
  static inline final AFTER = "after ";
  static inline final BEFORE = "before ";
  static inline final DISPLAY = "display";
  #if macro
  static var includePackProfiling:Array<String> = [];
  static var includeFolderProfiling:Array<String> = [];
  static var excludePackProfiling:Array<String> = [];
  static var includePackCoverage:Array<String> = [];
  static var includeFolderCoverage:Array<String> = [];
  static var excludePackCoverage:Array<String> = [];
  static var coverageContext:instrument.coverage.CoverageContext;
  static var context:InstrumentationContext;
  static var level:InstrumentationType = None;
  static var standardFolders:Array<String> = [];

  /**
   * calls that might turn out to be macro calls, before their instrumentation
   */
  static var originalCalls:Array<OriginalCall> = [];

  /**
   * all files with coverage instrumentation compiled by the current compilation server
   */
  @:persistent static var coveredFiles:Array<String> = [];

  public static function profiling(includes:IncludeExcludeFolders = null,
    folders:IncludeExcludeFolders = null,
    excludes:IncludeExcludeFolders = null)
  {
    if (Context.defined(DISPLAY))
    {
      return;
    }
    if (includes != null)
    {
      includePackProfiling = readIncludesExcludes(includes);
    }
    if (folders != null)
    {
      includeFolderProfiling = readIncludesExcludes(folders).map(normalizeFolder);
    }
    if (excludes != null)
    {
      excludePackProfiling = readIncludesExcludes(excludes);
    }
    for (pack in includePackProfiling)
    {
      Compiler.include(pack, true, excludePackProfiling, includeFolderProfiling);
    }

    switch (level)
    {
      case None:
        installMetadata();
        level = Profiling;
      case Coverage:
        level = Both;
      case Profiling | Both:
    }
    Compiler.define("instrument-profiler");
  }

  public static function coverage(includes:IncludeExcludeFolders = null,
    folders:IncludeExcludeFolders = null,
    excludes:IncludeExcludeFolders = null)
  {
    if (Context.defined(DISPLAY))
    {
      return;
    }
    if (includes != null)
    {
      includePackCoverage = readIncludesExcludes(includes);
    }
    if (folders != null)
    {
      includeFolderCoverage = readIncludesExcludes(folders).map(normalizeFolder);
    }
    if (excludes != null)
    {
      excludePackCoverage = readIncludesExcludes(excludes);
    }

    switch (level)
    {
      case None:
        installMetadata();
        level = Coverage;
      case Profiling:
        level = Both;
      case Coverage | Both:
        return;
    }
    // build macros don't run for modules cached by a compilation server, which would leave them out of the coverage data
    CompilationServer.invalidateFiles(coveredFiles);
    for (pack in includePackCoverage)
    {
      Compiler.include(pack, true, excludePackCoverage, includeFolderCoverage);
    }

    Context.onGenerate(onGenerate);
    Compiler.define("instrument-coverage");
  }

  static function readIncludesExcludes(inclExcl:EitherType<String, Array<String>>):Array<String>
  {
    var list:Array<String> = if (inclExcl is String)
    {
      var fileName:String = cast inclExcl;
      if (!FileSystem.exists(fileName))
      {
        // an empty list would include everything
        Context.fatalError('instrument: list file "$fileName" not found', Context.currentPos());
      }
      var content = File.getContent(fileName);
      content.split("\n").map(s -> s.trim()).filter(s -> s.length > 0);
    }
    else
    {
      inclExcl;
    }
    return list;
  }

  /**
   * removes `./`, and replaces `\` because Haxe uses `/` for source files on all platforms
   */
  static function normalizeFolder(folder:String):String
  {
    var path:String = Path.normalize(folder);
    if (path.length <= 0)
    {
      return ".";
    }
    return ~/[\/\\]$/.match(folder) ? Path.addTrailingSlash(path) : path;
  }

  static function installMetadata()
  {
    Compiler.addGlobalMetadata("", "@:build(instrument.Instrumentation.instrumentFields())", true, true, false);
    Compiler.addGlobalMetadata("Sys", "@:build(instrument.Instrumentation.sysExitField())", true, true, false);
    Compiler.addGlobalMetadata("haxe.EntryPoint", "@:build(instrument.Instrumentation.eventLoopField('run'))", true, true, false);
    Compiler.addGlobalMetadata("sys.thread.Thread", "@:build(instrument.Instrumentation.eventLoopField('processEvents'))", true, true, false);
    coverageContext = new CoverageContext();
    standardFolders = Compiler.getConfiguration().stdPath.map(normalizeFolder);
    Context.onGenerate(warnUnusedFilters);
    #if (!instrument_quiet)
    Sys.print("Instrumenting ");
    #end
  }

  static function filterType(pack:String, location:Location):InstrumentationType
  {
    var excludedProfiling:Bool = false;
    var excludedCoverage:Bool = false;
    for (excl in excludePackProfiling)
    {
      if (pack.startsWith(excl))
      {
        excludedProfiling = true;
        break;
      }
    }
    for (excl in excludePackCoverage)
    {
      if (pack.startsWith(excl))
      {
        excludedCoverage = true;
        break;
      }
    }
    if (excludedCoverage && excludedProfiling)
    {
      return None;
    }

    var fileName:String = Path.normalize(location.file.toString());
    var newLevel:InstrumentationType = level;
    if (excludedCoverage || !isIncluded(pack, fileName, includePackCoverage, includeFolderCoverage))
    {
      newLevel = newLevel.remove(Coverage);
    }
    if (excludedProfiling || !isIncluded(pack, fileName, includePackProfiling, includeFolderProfiling))
    {
      newLevel = newLevel.remove(Profiling);
    }
    return newLevel;
  }

  static function isIncluded(typeName:String, fileName:String, packs:Array<String>, folders:Array<String>):Bool
  {
    var isInPacks:Bool = packs.length <= 0 ? !isRuntimeType(typeName, fileName) : packs.exists(pack -> typeName.startsWith(pack));
    return isInPacks && (folders.length <= 0 || folders.exists(isInFolder.bind(fileName)));
  }

  /**
   * @return `true` for types of this library and the standard library. recording data uses them, so instrumenting all of them causes endless recursion
   */
  static function isRuntimeType(typeName:String, fileName:String):Bool
  {
    return typeName.startsWith("instrument.") || standardFolders.exists(isInFolder.bind(fileName));
  }

  static function isInFolder(fileName:String, folder:String):Bool
  {
    if (folder == ".")
    {
      return !Path.isAbsolute(fileName) && !fileName.startsWith("../");
    }
    return fileName.startsWith(folder);
  }

  /**
   * misspelled includes and folders would lead to reports with missing data.
   * excludes can be for types that only exist on other targets
   */
  static function warnUnusedFilters(types:Array<Type>)
  {
    var classes:Array<{name:String, fileName:String}> = [];
    for (type in types)
    {
      switch (type)
      {
        case TInst(_.get() => cls, _) if (!cls.isExtern && !cls.isInterface):
          classes.push({name: getFullTypeName(cls), fileName: Path.normalize(PositionTools.toLocation(cls.pos).file.toString())});
        case _:
      }
    }

    function warn(mode:String, packs:Array<String>, folders:Array<String>)
    {
      var unused:Array<String> = packs.filter(pack -> !classes.exists(cls -> isIncluded(cls.name, cls.fileName, [pack], folders)));
      unused = unused.concat(folders.filter(folder -> !classes.exists(cls -> isIncluded(cls.name, cls.fileName, packs, [folder]))));
      for (filter in unused)
      {
        Context.warning('instrument: "$filter" has no effect on $mode, no compiled class matches it together with the other filters', Context.currentPos());
      }
    }
    if (level != Profiling)
    {
      warn("coverage", includePackCoverage, includeFolderCoverage);
    }
    if (level != Coverage)
    {
      warn("profiling", includePackProfiling, includeFolderProfiling);
    }
  }

  static function filterTypeMeta(meta:MetaAccess, type:InstrumentationType):InstrumentationType
  {
    return filterFieldMeta(meta.get(), type);
  }

  static function filterFieldMeta(metadata:Null<Metadata>, type:InstrumentationType):InstrumentationType
  {
    if (metadata == null)
    {
      return type;
    }
    for (meta in metadata)
    {
      switch (meta.name)
      {
        case "ignoreInstrument" | ":ignoreInstrument" | "ignoreInstrumentation" | ":ignoreInstrumentation":
          return None;
        case "ignoreCoverage" | ":ignoreCoverage":
          type = type.remove(Coverage);
        case "ignoreProfiler" | ":ignoreProfiler":
          type = type.remove(Profiling);
      }
      if (type == None)
      {
        return None;
      }
    }
    return type;
  }

  static function filterFieldName(fieldName:String, type:InstrumentationType):InstrumentationType
  {
    var fullFieldName = '${context.pack}.${context.className}.$fieldName';

    for (exclude in excludePackCoverage)
    {
      if (fullFieldName.startsWith(exclude))
      {
        type = type.remove(Coverage);
        break;
      }
    }
    for (exclude in excludePackProfiling)
    {
      if (fullFieldName.startsWith(exclude))
      {
        type = type.remove(Profiling);
        break;
      }
    }
    return type;
  }

  static function instrumentFields():Null<Array<Field>>
  {
    if (Context.defined(DISPLAY))
    {
      return null;
    }

    switch (Context.getLocalType())
    {
      case TInst(_.get() => type, _):
        if (type.name == null || type.isExtern || type.isInterface)
        {
          return null;
        }
        context = makeInstrumentContext(type);
        // includes types without instrumentation, because instrumented code gets inlined into them
        switch (type.kind)
        {
          case KAbstractImpl(ref):
            context.isAbstract = true;
            context.isEnumAbstract = ref.get().meta.has(":enum");
            // the class implementing an abstract doesn't have the abstract's metadata
            disableNullSafety(ref.get().meta, type.pos);
          default:
        }
        disableNullSafety(type.meta, type.pos);
      default:
        return null;
    }
    if (context.level == None)
    {
      var usesInstrumentedCode:Bool = !isRuntimeType('${context.pack}.${context.className}', Path.normalize(context.typeInfo.file));
      if (!usesInstrumentedCode && !needsExitCallReplacement())
      {
        return null;
      }
      var fields:Array<Field> = Context.getBuildFields();
      var hasChanges:Bool = false;
      for (field in fields)
      {
        var hasExitCalls:Bool = replaceExitCalls(field);
        var hasConstant:Bool = usesInstrumentedCode && keepInlineConstant(field);
        hasChanges = hasChanges || hasExitCalls || hasConstant;
      }
      return hasChanges ? fields : null;
    }

    #if (!instrument_quiet)
    Sys.print(String.fromCharCode(0x8));
    Sys.print(". ");
    #end

    var fields:Array<Field> = Context.getBuildFields();
    var typeLevel:InstrumentationType = context.level;
    for (field in fields)
    {
      keepInlineConstant(field);
      if (field.access.contains(AMacro))
      {
        // only runs inside of the compiler
        continue;
      }
      context.level = filterFieldMeta(field.meta, typeLevel);
      context.level = filterFieldName(field.name, context.level);
      switch (context.level)
      {
        case None:
          replaceExitCalls(field);
          continue;
        case Coverage | Profiling | Both:
      }
      instrumentField(field);
    }
    if (context.typeInfo.fields.length <= 0 && fields.exists(field -> field.access.contains(AMacro)))
    {
      // no code of this type can run in the program
      coverageContext.types.remove(context.typeInfo);
    }
    return fields;
  }

  /**
   * inline variables have to stay constant, even if their values come from instrumented inline functions, operators or constructors
   *
   * @return `true` if the field was changed
   */
  static function keepInlineConstant(field:Field):Bool
  {
    var isInline:Bool = field.access.contains(AInline) || (context.isEnumAbstract && !field.access.contains(AStatic));
    return switch (field.kind)
    {
      case FVar(type, expr) if (isInline && expr != null && !isLiteral(expr, type)):
        field.kind = FVar(type, macro @:pos(expr.pos) InstrumentRuntime.InstrumentControl.inlineConstant($expr));
        true;
      case _:
        false;
    }
  }

  /**
   * @param type type hint. abstracts can convert literals with a function
   */
  static function isLiteral(expr:Expr, type:Null<ComplexType>):Bool
  {
    return switch (expr.expr)
    {
      case EConst(CIdent(name)) if (!["true", "false", "null"].contains(name)):
        false;
      case EConst(_):
        type == null || type.match(TPath({name: "Int" | "Float" | "String" | "Bool", pack: []}));
      case EUnop(_, _, e) | EParenthesis(e):
        isLiteral(e, type);
      case EBinop(_, e1, e2):
        isLiteral(e1, type) && isLiteral(e2, type);
      case _:
        false;
    }
  }

  static function disableNullSafety(meta:MetaAccess, pos:Position)
  {
    if (meta.has(NULLSAFETY_META))
    {
      meta.remove(NULLSAFETY_META);
      meta.add(NULLSAFETY_META, [macro Off], pos);
    }
  }

  static function getPackage(type:ClassType):String
  {
    var packParts:Array<String> = type.pack.copy();
    if (type.isPrivate)
    {
      packParts.pop();
    }
    return packParts.join(".");
  }

  static function getFullTypeName(type:ClassType):String
  {
    var pack:String = getPackage(type);
    return pack.length <= 0 ? type.name : '$pack.${type.name}';
  }

  static function makeInstrumentContext(type:ClassType):InstrumentationContext
  {
    var pack:String = getPackage(type);
    var location:Location = PositionTools.toLocation(type.pos);
    var typeLevel:InstrumentationType = filterType(getFullTypeName(type), location);
    typeLevel = filterTypeMeta(type.meta, typeLevel);

    var typeInfo:TypeInfo = new TypeInfo(
      coverageContext.nextId(),
      pack,
      type.name,
      location.locationToString(),
      location.file.toString(),
      location.range.start.line,
      location.range.end.line
    );
    switch (typeLevel)
    {
      case None | Profiling:
      case Coverage | Both:
        coverageContext.addType(typeInfo);
    }
    return {
      pack: pack,
      className: type.name,
      pos: type.pos,
      typeInfo: typeInfo,
      anonFuncCounter: 0,
      isInline: false,
      implicitReturn: false,
      isAbstract: false,
      isEnumAbstract: false,
      allReturns: false,
      level: typeLevel,
      missingBranches: []
    };
  }

  static function instrumentField(field:Field)
  {
    var funcName:String = field.name;
    if (funcName == "detectableInstances")
    {
      return;
    }
    initContext(field);

    switch (field.kind)
    {
      case FFun(fun) if (fun.expr != null):
        var isMain:Bool = (funcName == "main") && field.access.contains(AStatic) && fun.args.length <= 0;
        if (!field.access.contains(AExtern) && canRemoveInline(fun.expr))
        {
          if (field.access.remove(AInline))
          {
            field.meta = (field.meta ?? []).concat([{name: InlineConstant.WAS_INLINE_META, pos: field.pos}]);
          }
          context.isInline = false;
        }
        initFieldContext(field);
        removeNullSafety(field);
        context.allReturns = hasAllReturns(fun.expr, context.isInline);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + BEFORE + fun.expr.toString());
        #end
        fun.expr = instrumentExpr(ensureBlockExpr(fun.expr));
        fun.expr = instrumentFieldExpr(fun.expr, true, isMain);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + AFTER + fun.expr.toString());
        #end
      case FVar(type, expr) if (expr != null):
        if (context.isAbstract || context.isInline)
        {
          return;
        }
        initFieldContext(field);
        removeNullSafety(field);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + BEFORE + expr.toString());
        #end
        expr = instrumentExpr(ensureBlockValueExpr(expr));
        expr = instrumentFieldExpr(expr, false, false);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + AFTER + expr.toString());
        #end
        field.kind = FVar(type, expr);
      case FProp(get, set, type, expr) if (expr != null):
        if (context.isAbstract || context.isInline)
        {
          return;
        }
        initFieldContext(field);
        removeNullSafety(field);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + BEFORE + expr.toString());
        #end
        expr = instrumentExpr(ensureBlockValueExpr(expr));
        expr = instrumentFieldExpr(expr, false, false);
        #if debug_instrumentation
        Sys.println(debugPosition(field.pos) + AFTER + expr.toString());
        #end
        field.kind = FProp(get, set, type, expr);
      default:
    }
  }

  #if debug_instrumentation
  static function debugPosition(p:Position):String
  {
    var loc = PositionTools.toLocation(p);
    return '${loc.file}:${loc.range.start.line}: ';
  }
  #end

  static function canRemoveInline(expr:Expr):Bool
  {
    if (!context.isAbstract)
    {
      return true;
    }
    if (!context.isInline)
    {
      return true;
    }
    return false;
  }

  static function initContext(field:Field)
  {
    context.fieldInfo = null;
    context.field = field;
    context.pos = field.pos;
    context.fieldName = field.name;
    context.isInline = field.access.contains(AInline);
    context.allReturns = false;
    context.missingBranches = [];
    context.returnType = switch (field.kind)
    {
      case FFun(_) if (["new", "_new", "_hx_new"].contains(field.name)):
        // constructors have no type hint, but can't return a value. those of abstracts are called `_new` in Haxe 4 and `_hx_new` in Haxe 5
        macro :Void;
      case FFun(f):
        f.ret;
      case _:
        null;
    }
  }

  static function removeNullSafety(field:Field)
  {
    if (field.meta == null)
    {
      return;
    }
    for (meta in field.meta)
    {
      switch (meta.name)
      {
        case NULLSAFETY_META:
          meta.params = [macro Off];
        default:
      }
    }
  }

  static function initFieldContext(field:Field)
  {
    var typeFileName = context.typeInfo.location.locationFileName();

    var location:Location = PositionTools.toLocation(field.pos);
    var fieldInfo:FieldInfo = new FieldInfo(
      coverageContext.nextId(),
      field.name,
      location.locationToString(),
      location.range.start.line,
      location.range.end.line
    );
    switch (context.level)
    {
      case None | Profiling:
      case Coverage | Both:
        if (fieldInfo.location.startsWith(typeFileName))
        {
          context.typeInfo.addField(fieldInfo);
        }
        else
        {
          var typeInfo = coverageContext.findTypeInfo(location.file.toString(), location.range.start.line, location.range.end.line);
          if (typeInfo != null)
          {
            typeInfo.addField(fieldInfo);
          }
        }
    }
    context.fieldInfo = fieldInfo;
  }

  static function instrumentFieldExpr(expr:Expr, withProfiler:Bool, isMain:Bool):Expr
  {
    var withCoverage:Bool = true;
    var hadWithProfiler:Bool = withProfiler;
    switch (context.level)
    {
      case None:
        withProfiler = false;
        withCoverage = false;
      case Coverage:
        withProfiler = false;
      case Profiling:
        withCoverage = false;
      case Both:
    }
    var exprs:Array<Expr> = exprsFromBlock(expr);
    var location:Location = PositionTools.toLocation(context.pos);

    var addNullReturn:Bool = !context.allReturns;
    switch (context.field.kind)
    {
      case FVar(t, e):
      case FFun(f):
        if (f.ret == null || isVoid(f.ret))
        {
          addNullReturn = false;
        }
      case FProp(get, set, t, e):
    }
    if (withCoverage)
    {
      var covExpr:Expr = macro InstrumentRuntime.InstrumentCoverage.logExpression($v{context.fieldInfo.id});
      exprs.unshift(covExpr);
    }
    if (withProfiler)
    {
      var exit:Expr = macro InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
      var entry:Expr = macro var __profiler__id__:Int = InstrumentRuntime.InstrumentProfiler.enterFunction(
        $v{location.locationToString()},
        $v{context.className},
        $v{context.fieldName},
        null
      );
      exprs.unshift(entry);
      if (!context.allReturns)
      {
        exprs.push(exit);
      }
    }
    if (hadWithProfiler && addNullReturn)
    {
      var nullReturn:Expr = macro return cast null;
      exprs.push(nullReturn);
    }
    if (isMain)
    {
      if (context.returnType == null || isVoid(context.returnType))
      {
        // an early `return` only leaves the inner function, so reports still get generated
        var body:Expr = {
          expr: EFunction(FAnonymous, {
            args: [],
            expr: {
              expr: EBlock(exprs),
              pos: expr.pos
            }
          }),
          pos: expr.pos
        };
        var report:Expr = macro @:pos(expr.pos) InstrumentRuntime.InstrumentControl.endMain(cast $v{instrument.Instrumentation.level});
        exprs = [
          macro @:pos(expr.pos) InstrumentRuntime.InstrumentControl.startMain(),
          reportAfter(macro @:pos(expr.pos) ($body)(), report)
        ];
      }
      else
      {
        exprs.push(macro InstrumentRuntime.InstrumentControl.endInstrumentation(cast $v{instrument.Instrumentation.level}));
      }
    }
    return {
      expr: EBlock(exprs),
      pos: expr.pos
    };
  }

  /**
   * @return runs an expression and creates reports afterwards, even if it ends with an exception
   */
  static function reportAfter(expr:Expr, report:Expr):Expr
  {
    return macro @:pos(expr.pos)
    {
      try
      {
        $expr;
      }
      catch (e:Dynamic)
      {
        $report;
        InstrumentRuntime.InstrumentControl.rethrow(e);
      }
      $report;
    }
  }

  static function instrumentExpr(expr:Expr):Expr
  {
    return switch (expr.expr)
    {
      case EBlock(exprs):
        var instrumentedExprs = [];
        for (e in exprs)
        {
          switch (context.level)
          {
            case None | Profiling:
            case Coverage | Both:
              instrumentedExprs.push(logExpression(e));
          }
          if (e.expr.match(EBlock(_)))
          {
            // has its own scope, its variables can have the same names as others outside of it
            instrumentedExprs.push(instrumentExpr(e));
          }
          else
          {
            instrumentedExprs = addExprOrBlock(instrumentExpr(e), instrumentedExprs);
          }
          for (e in context.missingBranches)
          {
            instrumentedExprs.push(e);
          }
          context.missingBranches = [];
        }
        {
          expr: EBlock(instrumentedExprs),
          pos: expr.pos
        };

      case EFor(it, e):
        it = instrumentExpr(it);
        var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
        e = coverBranch(instrumentExpr(ensureBlockExpr(e)), e.pos, branchesInfo);
        {
          expr: EFor(it, e),
          pos: expr.pos
        };

      case EWhile(econd, e, normal):
        var branchesInfo:BranchesInfo = makeBranchesInfo(econd);
        coverWhileCondition(econd, e, normal, branchesInfo);

      case EIf(cond, eif, eelse):
        var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
        coverIfCondition(cond, eif, eelse, branchesInfo);

      case ETernary(cond, eif, eelse):
        var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
        coverTernaryCondition(cond, eif, eelse, branchesInfo);

      case EFunction(kind, f):
        if (f.expr == null)
        {
          return expr;
        }
        var outerReturnType:Null<ComplexType> = context.returnType;
        context.returnType = f.ret;
        switch (kind)
        {
          case null:
            return null;
          case FAnonymous:
            var allReturn:Bool = hasAllReturns(f.expr, false);
            f.expr = instrumentFunctionExpr(instrumentExpr(ensureBlockExpr(f.expr)), '<anon-${context.anonFuncCounter++}>', allReturn);
          case FNamed(name, inlined):
            var allReturn:Bool = hasAllReturns(f.expr, inlined == true);
            f.expr = instrumentFunctionExpr(instrumentExpr(ensureBlockExpr(f.expr)), name, allReturn);
          case FArrow:
            var allReturn:Bool = hasAllReturns(f.expr, false);
            f.expr = instrumentFunctionExpr(instrumentExpr(ensureBlockExpr(f.expr)), '<anon-arrow-${context.anonFuncCounter++}>', allReturn);
        }
        context.returnType = outerReturnType;
        {
          expr: EFunction(kind, f),
          pos: expr.pos
        };

      case EReturn(e):
        replaceReturn(e);
      case ETry(e, catches):
        replaceTry(e, catches);
      case EThrow(e):
        replaceThrow(e);

      case ECall(e, params):
        var losesObject:Bool = canLoseObject(e, params);
        var originalCall:Null<OriginalCall> = null;
        if (canBeMacroCall(e, params))
        {
          originalCall = {call: copyExpr(expr), firstId: coverageContext.nextId(), lastId: -1};
        }
        var instumentedExpr:Expr = expr.map(instrumentExpr);
        if (losesObject)
        {
          instumentedExpr = keepObject(instumentedExpr);
        }
        switch (instumentedExpr.expr)
        {
          case ECall({expr: EField({expr: EConst(CIdent("Sys"))}, "exit", _)}, [code]):
            instumentedExpr = replaceSysExit(code);
          case _:
        }
        if (originalCall != null)
        {
          originalCall.lastId = coverageContext.nextId();
          originalCalls.push(originalCall);
          instumentedExpr = macro @:pos(expr.pos) InstrumentRuntime.InstrumentControl.keepMacroCall($v{originalCalls.length - 1}, $instumentedExpr);
        }
        instumentedExpr;

      case ESwitch(e, cases, edef):
        var branchesInfo:BranchesInfo = makeBranchesInfo(expr);

        e = instrumentExpr(e);
        if (edef != null)
        {
          if (edef.expr != null)
          {
            edef = coverBranch(instrumentExpr(ensureBlockExpr(edef)), expr.pos, branchesInfo);
          }
          else
          {
            // unfortunately empty default branch does not have a position we can use
            edef = coverBranch(null, e.pos, branchesInfo);
          }
        }

        for (c in cases)
        {
          if (c.guard != null)
          {
            c.guard = coverBoolCondition(c.guard, makeBranchesInfo(c.guard));
          }
          if (c.expr == null)
          {
            var pos = expr.pos;
            var refExpr = null;
            if (c.values.length > 0)
            {
              var pos1 = PositionTools.getInfos(c.values[0].pos);
              var pos2 = PositionTools.getInfos(c.values[c.values.length - 1].pos);
              pos = PositionTools.make({
                file: pos1.file,
                min: pos1.min,
                max: pos2.max
              });
              refExpr = logExpression(c.values[0]);
            }
            c.expr = coverBranch(refExpr, pos, branchesInfo);
            continue;
          }
          c.expr = coverBranch(instrumentExpr(ensureBlockExpr(c.expr)), c.expr.pos, branchesInfo);
        }
        {
          expr: ESwitch(e, cases, edef),
          pos: expr.pos
        };

      case EUntyped(e):
        e = instrumentExpr(ensureBlockExpr(e));
        {
          expr: EUntyped(e),
          pos: expr.pos
        };

      case EMeta(s, e):
        if (s.name == ":inline")
        {
          // instrumented functions can't always be inlined
          return instrumentExpr(e);
        }
        if (s.name == ":implicitReturn")
        {
          context.implicitReturn = true;
          var expr = instrumentExpr(e);
          context.implicitReturn = false;
          return expr;
        }
        expr.map(instrumentExpr);

      case EVars(vars):
        var ret = [];
        for (v in vars)
        {
          if (v.expr == null)
          {
            ret.push(v);
            continue;
          }
          var v2:Var = {
            name: v.name,
            type: v.type,
            expr: instrumentExpr(v.expr)
          };
          if (v.isFinal != null)
          {
            v2.isFinal = v.isFinal;
          }
          if (v.isStatic != null)
          {
            v2.isStatic = v.isStatic;
          }
          if (v.meta != null)
          {
            v2.meta = v.meta;
          }
          ret.push(v2);
        }
        {
          expr: EVars(ret),
          pos: expr.pos
        };

      case EBinop(op, e1, e2):
        switch (op)
        {
          case OpBoolOr | OpBoolAnd:
            var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
            e1 = coverBoolCondition(e1, branchesInfo);
            e2 = coverBoolCondition(e2, branchesInfo);
            {
              expr: EBinop(op, e1, e2),
              pos: expr.pos
            };
          case OpEq | OpNotEq if (isNullLiteral(e2)):
            var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
            e1 = instrumentNullComparison(e1, e2);
            coverCondition({
              expr: EBinop(op, e1, e2),
              pos: expr.pos
            }, branchesInfo);
          case OpEq | OpNotEq if (isNullLiteral(e1)):
            var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
            e2 = instrumentNullComparison(e2, e1);
            coverCondition({
              expr: EBinop(op, e1, e2),
              pos: expr.pos
            }, branchesInfo);
          case OpEq | OpNotEq | OpGt | OpGte | OpLt | OpLte:
            var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
            e1 = instrumentExpr(ensureBlockExpr(e1));
            e2 = instrumentExpr(ensureBlockExpr(e2));
            coverCondition({
              expr: EBinop(op, e1, e2),
              pos: expr.pos
            }, branchesInfo);
          case OpNullCoal:
            var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
            coverNullCoal(e1, e2, branchesInfo);
          case OpAssignOp(OpNullCoal):
            coverNullCoalAssign(expr, e1, e2);
          default:
            expr.map(instrumentExpr);
        }
      case EField(e, field, Safe):
        e = instrumentExpr(ensureBlockExpr(e));
        {
          expr: EField(e, field, Safe),
          pos: expr.pos
        };
      case EConst(CString(_, SingleQuotes)):
        var parts:Null<Expr> = splitInterpolation(expr);
        parts == null ? expr : instrumentExpr(parts);
      default:
        expr.map(instrumentExpr);
    }
  }

  /**
   * Haxe splits calls like `object.method(argument)` into reading `object.method` and calling it, if an argument contains statements.
   * on JS and Neko that loses the object when its type is `Dynamic`. instrumentation adds statements to conditions and comparisons,
   * and calling a profiled function counts as a side effect, which splits earlier calls of a chain as well
   *
   * @return `true` if instrumenting a call can have this effect
   */
  static function canLoseObject(callee:Expr, params:Array<Expr>):Bool
  {
    if (!Context.defined("js") && !Context.defined("neko"))
    {
      return false;
    }
    return switch (callee.expr)
    {
      case EField({expr: EConst(CIdent("super"))}, _, _):
        false;
      case EField({expr: EConst(CIdent(name)) | EField(_, name, _)}, _, _) if (~/^_*[A-Z]/.match(name)):
        // static function
        false;
      case EField(_, _, _):
        params.exists(getsStatements);
      case _:
        false;
    }
  }

  /**
   * macros can depend on the exact expressions they get, so their arguments have to stay as they are.
   * only the typer knows which calls are macro calls
   */
  static function canBeMacroCall(callee:Expr, params:Array<Expr>):Bool
  {
    var name:String = switch (callee.expr)
    {
      case EConst(CIdent(name)):
        name;
      case EField({expr: EConst(CIdent("super"))}, _, _):
        return false;
      case EField(object, name, _) if (isFieldPath(object)):
        name;
      case _:
        return false;
    }
    if (name == "super" || name == "trace" || ~/^_*[A-Z]/.match(name))
    {
      // not a function, or constructor of an enum
      return false;
    }
    return params.exists(getsChanged);
  }

  /**
   * @param expr string in single quotes
   * @return concatenation of the parts of a string with `${...}`, or `null` if there is nothing to instrument in them
   */
  static function splitInterpolation(expr:Expr):Null<Expr>
  {
    return switch (expr.expr)
    {
      case EConst(CString(text, _)) if (text.contains("${")):
        try
        {
          var parts:Expr = MacroStringTools.formatString(text, expr.pos);
          getsChanged(parts) ? parts : null;
        }
        catch (e:Exception)
        {
          // either an argument of a macro with its own syntax, or the compiler reports the same error for the string
          null;
        }
      case _:
        null;
    }
  }

  /**
   * @return `true` if instrumentation changes an expression
   */
  static function getsChanged(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EFunction(_, _) | EUntyped(_) | EMeta({name: ":inline"}, _):
        true;
      case EConst(CString(_, SingleQuotes)):
        splitInterpolation(expr) != null;
      case _:
        var result:Bool = getsStatements(expr);
        expr.iter(e -> result = result || getsChanged(e));
        result;
    }
  }

  /**
   * @return copy that doesn't change when the original gets instrumented
   */
  static function copyExpr(expr:Expr):Expr
  {
    return {
      expr: switch (expr.expr)
      {
        case EVars(vars):
          EVars([
            for (v in vars)
            {
              var copy:Var = Reflect.copy(v);
              copy.expr = v.expr == null ? null : copyExpr(v.expr);
              copy;
            }
          ]);
        case EFunction(kind, f):
          EFunction(kind, {
            args: f.args,
            ret: f.ret,
            params: f.params,
            expr: f.expr == null ? null : copyExpr(f.expr)
          });
        case _:
          expr.map(copyExpr).expr;
      },
      pos: expr.pos
    };
  }

  /**
   * @return `true` if instrumentation adds statements to an expression
   */
  static function getsStatements(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EBinop(OpBoolAnd | OpBoolOr | OpEq | OpNotEq | OpGt | OpGte | OpLt | OpLte | OpNullCoal | OpAssignOp(OpNullCoal), _, _) | ETernary(_, _, _) | EIf(_, _, _):
        true;
      case EBlock(_) | ESwitch(_, _, _) | ETry(_, _) | EFor(_, _) | EWhile(_, _, _) | EField(_, _, Safe) | EThrow(_) | EReturn(_):
        true;
      case EFunction(_, _):
        false;
      case EConst(CString(_, SingleQuotes)):
        var parts:Null<Expr> = splitInterpolation(expr);
        parts != null && getsStatements(parts);
      case _:
        var result:Bool = false;
        expr.iter(e -> result = result || getsStatements(e));
        result;
    }
  }

  static function keepObject(call:Expr):Expr
  {
    return switch (call.expr)
    {
      case ECall({expr: EField(object, name, kind), pos: pos}, params) if (!isFieldPath(object)):
        // `callMethod` has to type the object, which must not happen more than once for chained calls
        macro @:pos(call.pos)
        {
          var _instrumentObject = $object;
          InstrumentRuntime.InstrumentControl.callMethod(${{
            expr: ECall({
              expr: EField(macro @:pos(object.pos) _instrumentObject, name, kind),
              pos: pos
            }, params),
            pos: call.pos
          }});
        }
      case _:
        macro @:pos(call.pos) InstrumentRuntime.InstrumentControl.callMethod($call);
    }
  }

  /**
   * @return `true` for variables and their fields, e.g. `some.object.field`
   */
  static function isFieldPath(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EConst(CIdent(_)):
        true;
      case EField(e, _, Normal | null):
        isFieldPath(e);
      case _:
        false;
    }
  }

  static function isTrueLiteral(expr:Expr):Bool
  {
    return expr.expr.match(EConst(CIdent("true")));
  }

  static function isNullLiteral(expr:Expr):Bool
  {
    return expr.expr.match(EConst(CIdent("null")));
  }

  /**
   * instruments the value side of a comparison with a `null` literal.
   *
   * the literal has to stay as it is: Haxe calls overloaded `==` and `!=` operators of abstracts
   * for anything but a literal `null`, so wrapping it in a block changes what the comparison does.
   * its coverage gets logged together with the value instead.
   */
  static function instrumentNullComparison(value:Expr, nullLiteral:Expr):Expr
  {
    value = instrumentExpr(ensureBlockExpr(value));
    switch (context.level)
    {
      case None | Profiling:
        return value;
      case Coverage | Both:
    }
    return {
      expr: EBlock([logExpression(nullLiteral)].concat(exprsFromBlock(value))),
      pos: value.pos
    };
  }

  static function addExprOrBlock(expr:Expr, exprs:Array<Expr>):Array<Expr>
  {
    switch (expr.expr)
    {
      case EBlock(blkExprs) if (blkExprs.length <= 0):
        exprs.push(expr);
      case EBlock(blkExprs):
        exprs = exprs.concat(blkExprs);
      case _:
        exprs.push(expr);
    }
    return exprs;
  }

  static function instrumentFunctionExpr(expr:Expr, name:String, allReturn:Bool):Expr
  {
    var exprs:Array<Expr> = exprsFromBlock(expr);
    switch (context.level)
    {
      case None | Coverage:
      case Profiling | Both:
        var location:Location = PositionTools.toLocation(expr.pos);
        var entry:Expr = macro @:pos(expr.pos) var __profiler__id__:Int = InstrumentRuntime.InstrumentProfiler.enterFunction(
          $v{location.locationToString()},
          $v{context.className},
          $v{name},
          null
        );
        exprs.unshift(entry);
        if (!allReturn)
        {
          exprs.push(macro @:pos(expr.pos) InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__));
        }
    }
    return {
      expr: EBlock(exprs),
      pos: expr.pos
    };
  }

  static function logExpression(expr:Expr):Expr
  {
    var fieldFileName = context.fieldInfo.location.locationFileName();

    var location:Location = PositionTools.toLocation(expr.pos);
    var expressionInfo:ExpressionInfo = new ExpressionInfo(
      coverageContext.nextId(),
      location.locationToString(),
      location.range.start.line,
      location.range.end.line
    );

    if (location.file.toString() == fieldFileName)
    {
      context.fieldInfo.addExpression(expressionInfo);
    }
    else
    {
      var fieldInfo = coverageContext.findFieldInfo(location.file.toString(), location.range.start.line, location.range.end.line);
      fieldInfo.addExpression(expressionInfo);
    }
    return macro @:pos(expr.pos) InstrumentRuntime.InstrumentCoverage.logExpression($v{expressionInfo.id});
  }

  static function makeBlock(expr:Expr):Expr
  {
    return {
      expr: EBlock([expr]),
      pos: expr.pos
    };
  }

  static function ensureBlockExpr(expr:Expr):Expr
  {
    return switch (expr.expr)
    {
      case EBlock(_):
        expr;
      default:
        makeBlock(expr);
    }
  }

  static function ensureBlockValueExpr(expr:Expr):Expr
  {
    return switch (expr.expr)
    {
      case EBlock([]):
        makeBlock(expr); // this is not an "empty block", it's an empty object declaration.
      case EBlock(_):
        expr;
      default:
        makeBlock(expr);
    }
  }

  static function exprsFromBlock(expr:Expr):Array<Expr>
  {
    return switch (expr.expr)
    {
      case EBlock(exprs):
        exprs;
      default:
        [expr];
    }
  }

  static function makeBranchesInfo(expr:Expr):BranchesInfo
  {
    var fieldFileName = context.fieldInfo.location.locationFileName();

    var location:Location = PositionTools.toLocation(expr.pos);
    var branchesInfo:BranchesInfo = new BranchesInfo(
      coverageContext.nextId(),
      location.locationToString(),
      location.range.start.line,
      location.range.end.line
    );

    if (location.file.toString() == fieldFileName)
    {
      context.fieldInfo.addBranches(branchesInfo);
    }
    else
    {
      var fieldInfo = coverageContext.findFieldInfo(location.file.toString(), location.range.start.line, location.range.end.line);
      fieldInfo.addBranches(branchesInfo);
    }
    return branchesInfo;
  }

  static function coverBranch(expr:Null<Expr>, pos:Position, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        if (expr == null)
        {
          return {
            expr: EBlock([]),
            pos: Context.currentPos()
          };
        }
        var exprs:Array<Expr> = exprsFromBlock(expr);
        return {
          expr: EBlock(exprs),
          pos: expr.pos
        };
      case Coverage:
      case Both:
    }
    var branchInfo:BranchInfo = if (expr == null)
    {
      new BranchInfo(coverageContext.nextId(), branchesInfo.location, branchesInfo.startLine, branchesInfo.endLine);
    }
    else
    {
      var location:Location = PositionTools.toLocation(expr.pos);
      new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    }
    branchesInfo.addBranch(branchInfo);
    var covExpr:Expr = macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchInfo.id});

    if (expr == null)
    {
      return covExpr;
    }
    var exprs:Array<Expr> = exprsFromBlock(expr);
    exprs.unshift(covExpr);

    return {
      expr: EBlock(exprs),
      pos: expr.pos
    };
  }

  static function coverBoolCondition(expr:Expr, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        var exprs:Array<Expr> = exprsFromBlock(instrumentExpr(expr));
        return {
          expr: EBlock(exprs),
          pos: expr.pos
        };
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(expr.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    // a single call, because Neko can't load functions with too many nested variables
    return {
      expr: ECall(macro @:pos(expr.pos) InstrumentRuntime.InstrumentCoverage.logCondition, [
        macro $v{branchTrue.id},
        macro $v{branchFalse.id},
        instrumentExpr(ensureBlockExpr(expr))
      ]),
      pos: expr.pos
    };
  }

  static function coverWhileCondition(cond:Expr, bodyExpr:Expr, normalWhile:Bool, branchesInfo:BranchesInfo):Expr
  {
    // has to stay a literal, because Haxe needs to know that code after the loop can't be reached
    var isEndless:Bool = isTrueLiteral(cond);
    switch (context.level)
    {
      case None | Profiling:
        if (!isEndless)
        {
          cond = instrumentExpr(ensureBlockExpr(cond));
        }
        bodyExpr = instrumentExpr(ensureBlockExpr(bodyExpr));
        return {
          expr: EWhile(cond, bodyExpr, normalWhile),
          pos: cond.pos
        };
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(bodyExpr.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    location = PositionTools.toLocation(cond.pos);
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    bodyExpr = instrumentExpr(ensureBlockExpr(bodyExpr));
    if (isEndless)
    {
      return {
        expr: EWhile(cond, {
          expr: EBlock([
            logExpression(cond),
            macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchTrue.id})
          ].concat(exprsFromBlock(bodyExpr))),
          pos: bodyExpr.pos
        }, normalWhile),
        pos: cond.pos
      };
    }

    var varExpr:Expr = {
      expr: EVars([{
        name: "_instrumentValue",
        type: null,
        expr: instrumentExpr(ensureBlockExpr(cond))
      }]),
      pos: cond.pos
    };
    var trueExpr:Expr = {
      expr: EBlock([
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchTrue.id}),
        macro true
      ]),
      pos: cond.pos
    }
    var falseExpr:Expr = {
      expr: EBlock([
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchFalse.id}),
        macro false
      ]),
      pos: cond.pos
    }
    var ifExpr:Expr = {
      expr: EIf(macro cast _instrumentValue, trueExpr, falseExpr),
      pos: cond.pos
    };
    var condBlock = {
      expr: EBlock([varExpr, ifExpr]),
      pos: cond.pos
    };
    return {
      expr: EWhile(condBlock, bodyExpr, normalWhile),
      pos: cond.pos
    };
  }

  static function coverIfCondition(cond:Expr, ifExpr:Expr, elseExpr:Null<Expr>, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        cond = {
          expr: EBlock(exprsFromBlock(instrumentExpr(cond))),
          pos: cond.pos
        };
        ifExpr = {
          expr: EBlock(exprsFromBlock(instrumentExpr(ifExpr))),
          pos: ifExpr.pos
        };
        if (elseExpr != null)
        {
          elseExpr = {
            expr: EBlock(exprsFromBlock(instrumentExpr(elseExpr))),
            pos: elseExpr.pos
          };
        }
        return {
          expr: EIf(cond, ifExpr, elseExpr),
          pos: cond.pos
        };
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(ifExpr.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    if (elseExpr == null)
    {
      location = PositionTools.toLocation(cond.pos);
    }
    else
    {
      location = PositionTools.toLocation(elseExpr.pos);
    }
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    var ifReturns:Bool = hasAllReturns(ifExpr, context.isInline);
    if (elseExpr != null)
    {
      elseExpr = instrumentExpr(ensureBlockExpr(elseExpr));
    }
    ifExpr = instrumentExpr(ensureBlockExpr(ifExpr));
    var varExpr:Expr = {
      expr: EVars([{
        name: "_instrumentValue",
        type: null,
        expr: instrumentExpr(ensureBlockExpr(cond))
      }]),
      pos: cond.pos
    };
    var trueExpr:Expr = {
      expr: EBlock(addExprOrBlock(ifExpr, [
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchTrue.id}),
        logExpression(ifExpr)
      ])),
      pos: ifExpr.pos
    };
    var exprs:Array<Expr> = [varExpr];
    var falseExprs:Array<Expr> = [macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchFalse.id})];
    var falseExpr:Null<Expr> = null;
    if (elseExpr == null)
    {
      if (!ifReturns)
      {
        falseExprs.push(logExpression(cond));
      }
      // the original `if` has to stay the last expression and must not gain an `else`,
      // otherwise array and map comprehensions add an element whenever the condition is false
      exprs.push({
        expr: EIf(macro cast _instrumentValue, macro {}, macro $b{falseExprs}),
        pos: cond.pos
      });
    }
    else
    {
      falseExprs.push(logExpression(elseExpr));
      falseExpr = {
        expr: EBlock(addExprOrBlock(elseExpr, falseExprs)),
        pos: elseExpr.pos
      };
    }
    exprs.push({
      expr: EIf(macro cast _instrumentValue, trueExpr, falseExpr),
      pos: cond.pos
    });
    return {
      expr: EBlock(exprs),
      pos: cond.pos
    };
  }

  static function coverTernaryCondition(cond:Expr, ifExpr:Expr, elseExpr:Expr, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        cond = {
          expr: EBlock(exprsFromBlock(instrumentExpr(cond))),
          pos: cond.pos
        };
        ifExpr = {
          expr: EBlock(exprsFromBlock(instrumentExpr(ifExpr))),
          pos: ifExpr.pos
        };
        elseExpr = {
          expr: EBlock(exprsFromBlock(instrumentExpr(elseExpr))),
          pos: elseExpr.pos
        };

        return {
          expr: ETernary(cond, ifExpr, elseExpr),
          pos: cond.pos
        };
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(cond.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    var varExpr:Expr = {
      expr: EVars([{
        name: "_instrumentValue",
        type: null,
        expr: instrumentExpr(ensureBlockExpr(cond))
      }]),
      pos: cond.pos
    };
    var trueExpr:Expr = {
      expr: EBlock([
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchTrue.id}),
        instrumentExpr(ifExpr)
      ]),
      pos: ifExpr.pos
    }
    var falseExpr:Expr = {
      expr: EBlock([
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchFalse.id}),
        instrumentExpr(elseExpr)
      ]),
      pos: elseExpr.pos
    }

    var ternaryExpr:Expr = {
      expr: ETernary(macro cast _instrumentValue, trueExpr, falseExpr),
      pos: cond.pos
    };
    return {
      expr: EBlock([varExpr, ternaryExpr]),
      pos: cond.pos
    };
  }

  static function coverCondition(expr:Expr, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        return expr;
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(expr.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    // overloaded operators can return any type, which has to stay the same
    return {
      expr: ECall(macro @:pos(expr.pos) InstrumentRuntime.InstrumentCoverage.logComparison, [
        macro $v{branchTrue.id},
        macro $v{branchFalse.id},
        expr
      ]),
      pos: expr.pos
    };
  }

  static function coverNullCoal(exprLeft:Expr, exprRight:Expr, branchesInfo:BranchesInfo):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        exprLeft = {
          expr: EBlock(exprsFromBlock(instrumentExpr(exprLeft))),
          pos: exprLeft.pos
        };
        exprRight = {
          expr: EBlock(exprsFromBlock(instrumentExpr(exprRight))),
          pos: exprRight.pos
        };
        return {
          expr: EBinop(OpNullCoal, exprLeft, exprRight),
          pos: exprLeft.pos
        };
      case Coverage:
      case Both:
    }
    var location:Location = PositionTools.toLocation(exprLeft.pos);
    var branchTrue:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    var branchFalse:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchTrue);
    branchesInfo.addBranch(branchFalse);

    // both sides have to keep their types, comparing the left side with `null` here would not compile for types that can't be `null`
    var loggedLeft:Expr = {
      expr: ECall(macro @:pos(exprLeft.pos) InstrumentRuntime.InstrumentCoverage.logNotNull, [
        macro $v{branchTrue.id},
        instrumentExpr(ensureBlockExpr(exprLeft))
      ]),
      pos: exprLeft.pos
    };
    var loggedRight:Expr = {
      expr: EBlock([
        macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branchFalse.id}),
        logExpression(exprRight),
        instrumentExpr(exprRight)
      ]),
      pos: exprRight.pos
    };
    return {
      expr: EBinop(OpNullCoal, loggedLeft, loggedRight),
      pos: exprLeft.pos
    };
  }

  /**
   * @param expr assignment like `target ??= value`, which only calculates the value if the target is `null`
   */
  static function coverNullCoalAssign(expr:Expr, target:Expr, value:Expr):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        return expr.map(instrumentExpr);
      case Coverage:
      case Both:
    }
    var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
    var location:Location = PositionTools.toLocation(target.pos);
    var branchKept:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    var branchAssigned:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
    branchesInfo.addBranch(branchKept);
    branchesInfo.addBranch(branchAssigned);

    var loggedValue:Expr = macro @:pos(value.pos)
      {
        _instrumentAssigned = true;
        InstrumentRuntime.InstrumentCoverage.logBranch($v{branchAssigned.id});
        ${logExpression(value)};
        ${instrumentExpr(value)};
      };
    var assignment:Expr = {
      expr: EBinop(OpAssignOp(OpNullCoal), instrumentExpr(target), loggedValue),
      pos: expr.pos
    };
    return macro @:pos(expr.pos)
      {
        var _instrumentAssigned:Bool = false;
        var _instrumentValue = $assignment;
        if (!_instrumentAssigned)
        {
          InstrumentRuntime.InstrumentCoverage.logBranch($v{branchKept.id});
        }
        _instrumentValue;
      };
  }

  /**
   * @param isInline whether the expression belongs to a function that stays inline
   */
  static function hasAllReturns(expr:Expr, isInline:Bool):Bool
  {
    if ((expr == null) || (expr.expr == null))
    {
      return false;
    }
    return switch (expr.expr)
    {
      case EBlock(exprs):
        for (e in exprs)
        {
          if (hasAllReturns(e, isInline))
          {
            return true;
          }
        }
        false;
      case EIf(econd, eif, eelse):
        var result:Bool = hasAllReturns(eif, isInline);
        if (eelse != null)
        {
          result = result && hasAllReturns(eelse, isInline);
        }
        else
        {
          return false;
        }
        result;
      case ESwitch(e, cases, edef):
        // without a default branch there might be values that don't match any case.
        // inline functions can only return from a `switch` that is exhaustive, Haxe rejects others as "not final return"
        var result:Bool = (edef == null) ? isInline && containsReturn(expr) : hasAllReturns(edef, isInline);
        for (c in cases)
        {
          result = result && hasAllReturns(c.expr, isInline);
        }
        result;
      case ETry(e, catches):
        var result:Bool = hasAllReturns(e, isInline);
        for (c in catches)
        {
          result = result && hasAllReturns(c.expr, isInline);
        }
        result;
      case EWhile(econd, e, _):
        // only ends with a `return`, `throw` or `break`
        isTrueLiteral(econd) && !containsBreak(e);
      case EUntyped(e):
        hasAllReturns(e, isInline);
      case EReturn(e):
        true;
      case EThrow(e):
        true;
      case EMeta(s, e):
        hasAllReturns(e, isInline);
      default:
        false;
    }
  }

  /**
   * @return `true` if there is a `return` anywhere inside of an expression, except for those of nested functions
   */
  static function containsReturn(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EReturn(_):
        true;
      case EFunction(_, _):
        false;
      case _:
        var result:Bool = false;
        expr.iter(e -> result = result || containsReturn(e));
        result;
    }
  }

  /**
   * @return `true` if there is a `break` inside of a loop's body that ends this loop
   */
  static function containsBreak(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EBreak:
        true;
      case EWhile(_, _, _) | EFor(_, _) | EFunction(_, _):
        false;
      case _:
        var result:Bool = false;
        expr.iter(e -> result = result || containsBreak(e));
        result;
    }
  }

  static function replaceReturn(expr:Expr):Expr
  {
    // only applies to this return, but not to those inside of an arrow function's body
    var implicitReturn:Bool = context.implicitReturn;
    context.implicitReturn = false;
    switch (context.level)
    {
      case None | Coverage if (implicitReturn):
        if (expr == null)
        {
          return macro @:pos(Context.currentPos())
          {
            @:implicitReturn return;
          };
        }
        return macro @:pos(expr.pos)
        {
          @:implicitReturn return (${instrumentExpr(expr)});
        };
      case None | Coverage:
        if (expr == null)
        {
          return {
            expr: EReturn(null),
            pos: Context.currentPos()
          };
        }
        return {
          expr: EReturn(instrumentExpr(expr)),
          pos: expr.pos
        };
      case Profiling:
      case Both:
    }
    if (expr == null)
    {
      return macro @:pos(Context.currentPos())
      {
        InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
        return;
      };
    }
    switch (expr.expr)
    {
      case EReturn(e):
        // `return return value`, only the inner one has a value
        return replaceReturn(e);
      case EThrow(e):
        return macro @:pos(expr.pos)
        {
          var result = (${instrumentExpr(e)});
          InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
          @:implicitReturn return throw result;
        };
      case _:
    }

    var returnType:Null<ComplexType> = context.returnType;
    if (returnType == null)
    {
      var returnExpr:Expr = {
        expr: EReturn(exitAfterValue(expr)),
        pos: expr.pos
      };
      return implicitReturn ? macro @:pos(expr.pos) @:implicitReturn $returnExpr : returnExpr;
    }
    if (isVoid(returnType))
    {
      return macro @:pos(expr.pos)
      {
        ${instrumentExpr(expr)};
        InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
        return;
      };
    }

    // without the type hint, expressions relying on the function's return type for inference fail to compile
    return macro @:pos(expr.pos)
    {
      var result:$returnType = (${instrumentExpr(expr)});
      InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
      return (result);
    };
  }

  /**
   * instruments a returned value, and records the function's exit after calculating it.
   * for functions without a return type hint, including arrow functions
   */
  static function exitAfterValue(value:Expr):Expr
  {
    var valueExprs:Array<Expr> = exprsFromBlock(value);
    var hasBlockBody:Bool = value.expr.match(EBlock(_)) && valueExprs.length > 0;
    var maybeVoid:Bool = canBeVoid(hasBlockBody ? valueExprs[valueExprs.length - 1] : value);
    value = instrumentExpr(value);
    if (!hasBlockBody)
    {
      return macro @:pos(value.pos) InstrumentRuntime.InstrumentControl.exitAfter(__profiler__id__, $v{maybeVoid}, $value);
    }

    // body of an arrow function, only its last expression is a value
    var exprs:Array<Expr> = exprsFromBlock(value).copy();
    var last:Expr = exprs[exprs.length - 1];
    switch (last.expr)
    {
      case EReturn(_) | EThrow(_):
      case EVars(_) | EFor(_, _) | EWhile(_, _, _) | EIf(_, _, null):
        exprs.push(macro @:pos(last.pos) InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__));
      case _:
        exprs[exprs.length - 1] = macro @:pos(last.pos) InstrumentRuntime.InstrumentControl.exitAfter(__profiler__id__, $v{maybeVoid}, $last);
    }
    return {
      expr: EBlock(exprs),
      pos: value.pos
    };
  }

  /**
   * @return `false` if an expression has a value for sure, `true` if only its type can tell
   */
  static function canBeVoid(expr:Expr):Bool
  {
    return switch (expr.expr)
    {
      case EConst(_) | EBinop(_, _, _) | EUnop(_, _, _) | EArray(_, _) | EField(_, _, _) | EObjectDecl(_) | EArrayDecl(_) | ENew(_, _) | EFunction(_, _):
        false;
      case EParenthesis(e):
        canBeVoid(e);
      case _:
        true;
    }
  }

  static function isVoid(type:Null<ComplexType>):Bool
  {
    return switch (type)
    {
      case TPath({name: "Void"}) | TPath({name: "StdTypes", sub: "Void"}):
        true;
      case _:
        false;
    }
  }

  static function replaceTry(expr:Expr, catches:Array<Catch>):Expr
  {
    switch (context.level)
    {
      case None | Profiling:
        expr = instrumentExpr(ensureBlockExpr(expr));
        for (c in catches)
        {
          c.expr = replaceCatch(c.expr, null);
        }

        return {
          expr: ETry(expr, catches),
          pos: expr.pos
        };
      case Coverage:
      case Both:
    }
    var branchesInfo:BranchesInfo = makeBranchesInfo(expr);
    expr = coverBranch(instrumentExpr(ensureBlockExpr(expr)), expr.pos, branchesInfo);

    for (c in catches)
    {
      var location:Location = PositionTools.toLocation(c.expr.pos);
      var branchCatch:BranchInfo = new BranchInfo(coverageContext.nextId(), location.locationToString(), location.range.start.line, location.range.end.line);
      branchesInfo.addBranch(branchCatch);
      c.expr = replaceCatch(c.expr, branchCatch);
    }

    return {
      expr: ETry(expr, catches),
      pos: expr.pos
    };
  }

  static function replaceCatch(expr:Expr, branch:Null<BranchInfo>):Expr
  {
    expr = instrumentExpr(ensureBlockExpr(expr));

    var exprs:Array<Expr> = exprsFromBlock(expr);
    if (branch != null)
    {
      exprs.unshift(macro InstrumentRuntime.InstrumentCoverage.logBranch($v{branch.id}));
    }
    switch (context.level)
    {
      case Profiling | Both:
        exprs.unshift(macro InstrumentRuntime.InstrumentProfiler.cancelExitFunction(__profiler__id__));
      case _:
    }
    return {
      expr: EBlock(exprs),
      pos: expr.pos
    };
  }

  static function replaceThrow(expr:Expr):Expr
  {
    switch (context.level)
    {
      case None | Coverage:
        return {
          expr: EThrow(instrumentExpr(expr)),
          pos: expr.pos
        };
      case Profiling:
      case Both:
    }

    return macro @:pos(expr.pos)
    {
      var result = (${instrumentExpr(expr)});
      InstrumentRuntime.InstrumentProfiler.exitFunction(__profiler__id__);
      throw result;
    };
  }

  /**
   * @param code exit code, its calculation is part of the reports
   */
  static function replaceSysExit(code:Expr):Expr
  {
    return (macro
      {
        var _instrumentExitCode:Int = $code;
        InstrumentRuntime.InstrumentControl.finishReports(cast $v{instrument.Instrumentation.level});
        Sys.exit(_instrumentExitCode);
      });
  }

  static function sysExitField():Null<Array<Field>>
  {
    if (Context.defined(DISPLAY))
    {
      return null;
    }
    var ref:Ref<ClassType> = Context.getLocalClass();
    if (ref == null)
    {
      return null;
    }
    var cls:ClassType = ref.get();
    if (cls.isInterface || cls.name == null)
    {
      return null;
    }
    var fields:Array<Field> = Context.getBuildFields();
    for (field in fields)
    {
      switch (field.name)
      {
        case "exit":
          hookExit(field);
        case _:
      }
    }
    return fields;
  }

  /**
   * `sysExitField` has no effect on targets where `Sys.exit` is a native function
   */
  static function needsExitCallReplacement():Bool
  {
    return (Context.defined("hl") || Context.defined("eval")) && !'${context.pack}.'.startsWith("instrument.");
  }

  /**
   * creates reports before calls of `Sys.exit` in a field without instrumentation
   *
   * @return `true` if field contains such calls
   */
  static function replaceExitCalls(field:Field):Bool
  {
    if (!needsExitCallReplacement())
    {
      return false;
    }
    var changed:Bool = false;
    function replace(expr:Expr):Expr
    {
      return switch (expr.expr)
      {
        case ECall({expr: EField({expr: EConst(CIdent("Sys"))}, "exit", _)}, [code]):
          changed = true;
          {
            expr: replaceSysExit(code).expr,
            pos: expr.pos
          };
        default:
          expr.map(replace);
      }
    }
    switch (field.kind)
    {
      case FFun(f) if (f.expr != null && !field.access.contains(AMacro)):
        f.expr = replace(f.expr);
      case _:
    }
    return changed;
  }

  static function hookExit(field:Field)
  {
    var endProfiler:Expr = macro InstrumentRuntime.InstrumentControl.finishReports(cast $v{instrument.Instrumentation.level});

    switch (field.kind)
    {
      case FVar(t, e):
      case FFun(f):
        if (f.expr == null)
        {
          return;
        }
        switch (f.expr.expr)
        {
          case EBlock(exprs):
            exprs.unshift(endProfiler);
          case _:
        }
      case FProp(get, set, t, e):
    }
  }

  /**
   * `main` ends before timers and other events run, so reports have to be created again when a function that runs all of them returns.
   *
   * @param name name of the function in the current type
   */
  static function eventLoopField(name:String):Null<Array<Field>>
  {
    // does not wait for events on JS
    if (Context.defined(DISPLAY) || !Context.defined("sys") || Context.defined("js"))
    {
      return null;
    }
    var fields:Array<Field> = Context.getBuildFields();
    for (field in fields)
    {
      switch (field.kind)
      {
        case FFun(f) if (field.name == name && f.expr != null):
          var report:Expr = macro InstrumentRuntime.InstrumentControl.updateReports(cast $v{instrument.Instrumentation.level});
          f.expr = reportAfter(f.expr, report);
        case _:
      }
    }
    return fields;
  }

  /**
   * function with a returned value that currently gets typed only to find out if it has one
   */
  static var probedFunction:Null<String> = null;

  static function getCurrentFunction():String
  {
    return '${Context.getLocalClass()}.${Context.getLocalMethod()}';
  }

  /**
   * @return `true` if an expression does not have a value
   */
  static function hasVoidType(expr:Expr):Bool
  {
    var outerFunction:Null<String> = probedFunction;
    probedFunction = getCurrentFunction();
    try
    {
      // only uses the type: reusing the typed expression breaks type inference of generic calls
      var result:Bool = isVoidType(Context.typeof(expr));
      probedFunction = outerFunction;
      return result;
    }
    catch (e:Exception)
    {
      probedFunction = outerFunction;
      throw e;
    }
  }

  static function isVoidType(type:Type):Bool
  {
    return Context.follow(type).match(TAbstract(_.get() => {pack: [], name: "Void"}, _));
  }

  /**
   * @return type hint for a type, or `null` if there is none that works at the current position, e.g. for some private types
   */
  static function findTypeHint(type:Type, pos:Position):Null<ComplexType>
  {
    try
    {
      var typeHint:Null<ComplexType> = Context.toComplexType(type);
      return (typeHint != null && Context.unify(Context.resolveType(typeHint, pos), type)) ? typeHint : null;
    }
    catch (e:Exception)
    {
      return null;
    }
  }

  static function callsMacro(expr:TypedExpr):Bool
  {
    return switch (expr.expr)
    {
      case TField(_, FStatic(_, _.get() => field)):
        field.kind.match(FMethod(MethMacro));
      case _:
        var result:Bool = false;
        expr.iter(e -> result = result || callsMacro(e));
        result;
    }
  }

  static function isMacroFunction(callee:Expr):Bool
  {
    try
    {
      var typed:TypedExpr = Context.typeExpr(callee);
      // static extensions become a closure that calls the function
      return typed.expr.match(TCall({expr: TFunction(_)}, _)) && callsMacro(typed);
    }
    catch (e:Exception)
    {
      // other errors, e.g. for enum constructors that need an expected type, don't say anything about the call
      return e.message.contains("Macro functions must be called immediately");
    }
  }

  static function onGenerate(types:Array<Type>)
  {
    coverageContext.applyIgnoredIds();
    var typeData:String = haxe.Json.stringify(Instrumentation.coverageContext.types);
    Context.addResource(instrument.coverage.Coverage.RESOURCE_NAME, haxe.io.Bytes.ofString(typeData));
    for (type in coverageContext.types)
    {
      if (!coveredFiles.contains(type.file))
      {
        coveredFiles.push(type.file);
      }
    }
    #if (!instrument_quiet)
    Sys.println("");
    Sys.println("");
    #end
  }
  #end

  /**
   * evaluates a returned value, and records the function's exit afterwards.
   * only the typer knows if there is a value at all, and which type it has to have, which build macros are too early for
   *
   * @param profilerId id of the function's recorded entry
   * @param maybeVoid `false` if value can't be of type `Void`
   * @param value returned value
   */
  @:noCompletion
  macro public static function exitAfter(profilerId:ExprOf<Int>, maybeVoid:Bool, value:Expr):Expr
  {
    if (probedFunction != null && probedFunction == getCurrentFunction())
    {
      // part of a value that will be typed again. looking for its type here would repeat that for every level of nested functions
      return value;
    }
    var exit:Expr = macro @:pos(value.pos) InstrumentRuntime.InstrumentProfiler.exitFunction($profilerId);
    var expected:Null<Type> = Context.getExpectedType();
    // there is no expected type when nothing uses the value, e.g. in a callback without a return value
    var isStatement:Bool = expected == null || isVoidType(expected);
    var isUnknown:Bool = !isStatement && Context.follow(expected).match(TMono(_));
    if (isUnknown && value.expr.match(ECast(_, null)))
    {
      // has no type of its own, and could still turn out to be `Void` because of another `return`
      return macro @:pos(value.pos)
      {
        var result:Dynamic = $value;
        $exit;
        cast result;
      }
    }
    if (isUnknown && maybeVoid)
    {
      try
      {
        isStatement = hasVoidType(value);
      }
      catch (e:Exception)
      {
        // not usable as a value, e.g. an `if` with branches of different types
        return macro @:pos(value.pos)
        {
          $exit;
          $value;
        }
      }
    }
    if (isStatement)
    {
      return macro @:pos(value.pos)
      {
        $value;
        $exit;
      }
    }

    var typeHint:Null<ComplexType> = null;
    if (!isUnknown)
    {
      typeHint = findTypeHint(expected, value.pos);
      if (typeHint == null)
      {
        // parts of the type are not known yet, or it's private. the value might need it to compile,
        // so the variable gets the same type from an expression instead
        var empty:TypedExpr = {
          expr: TCast(Context.typeExpr(macro @:pos(value.pos) (null : Dynamic)), null),
          t: expected,
          pos: value.pos
        };
        return macro @:pos(value.pos)
        {
          var result = ${Context.storeTypedExpr(empty)};
          result = $value;
          $exit;
          result;
        }
      }
    }
    return macro @:pos(value.pos)
    {
      var result:$typeHint = $value;
      $exit;
      result;
    }
  }

  /**
   * @param index index of the call before its instrumentation
   * @param call instrumented call
   */
  @:noCompletion
  macro public static function keepMacroCall(index:Int, call:Expr):Expr
  {
    var originalCall:OriginalCall = originalCalls[index];
    return switch (originalCall.call.expr)
    {
      case ECall(callee, _) if (isMacroFunction(callee)):
        coverageContext.ignoreIds(originalCall.firstId, originalCall.lastId);
        originalCall.call;
      case _:
        call;
    }
  }

  /**
   * @param value value of an inline variable
   */
  @:noCompletion
  macro public static function inlineConstant(value:Expr):Expr
  {
    var typeHint:Null<ComplexType> = null;
    var expected:Null<Type> = Context.getExpectedType();
    if (expected != null && !Context.follow(expected).match(TMono(_)))
    {
      typeHint = findTypeHint(expected, value.pos);
    }
    try
    {
      var constant:Null<TypedExpr> = InlineConstant.evaluate(Context.typeExpr(typeHint == null ? value : macro @:pos(value.pos) ($value : $typeHint)));
      return constant == null ? value : Context.storeTypedExpr(constant);
    }
    catch (e:Exception)
    {
      // the compiler reports the same error for the value
      return value;
    }
  }

  /**
   * calls a method without losing its object. only the typer knows if the object's type is `Dynamic`
   *
   * @param call call of a method, its object is a variable or field
   */
  @:noCompletion
  macro public static function callMethod(call:Expr):Expr
  {
    return switch (call.expr)
    {
      case ECall({expr: EField(object, name, kind), pos: pos}, params):
        var method:Null<TypedExpr> = try
        {
          Context.typeExpr({expr: EField(object, name, Normal), pos: pos});
        }
        catch (e:Exception)
        {
          // e.g. a macro function, which can only be typed together with its arguments
          null;
        }
        switch (method)
        {
          case {expr: TField(_, FDynamic(_)), t: Context.follow(_) => type = (TDynamic(null) | TMono(_))}:
            var args:Expr = {expr: EArrayDecl(params), pos: call.pos};
            var result:Expr = macro @:pos(call.pos) InstrumentRuntime.InstrumentControl.callDynamic($object, $v{name}, ($args : Array<Dynamic>));
            if (type.match(TMono(_)))
            {
              result = macro @:pos(call.pos) cast $result;
            }
            kind == Safe ? macro @:pos(call.pos) ($object == null ? null : $result) : result;
          case _:
            call;
        }
      case _:
        call;
    }
  }

  @:noCompletion
  public static function callDynamic(object:Dynamic, name:String, args:Array<Dynamic>):Dynamic
  {
    return Reflect.callMethod(object, Reflect.field(object, name), args);
  }

  macro public static function workspaceFolder():ExprOf<String>
  {
    return macro $v{Sys.getCwd()};
  }

  /**
   * number of running `main` functions, because the one of the program can call those of other types
   */
  static var runningMains:Int = 0;

  @:noCompletion
  public static function startMain()
  {
    runningMains++;
  }

  /**
   * creates reports at the end of the outermost `main`
   */
  @:noCompletion
  public static function endMain(instrumentLevel:InstrumentationType)
  {
    runningMains--;
    if (runningMains > 0)
    {
      return;
    }
    finishReports(instrumentLevel);
    #if nodejs
    js.Syntax.code("process.on('exit', {0})", () -> updateReports(instrumentLevel));
    #end
  }

  static var hasReports:Bool = false;

  /**
   * creates reports at the end of the program, unless the last ones are still complete.
   * a program can end in more than one step, e.g. `Sys.exit` throws an exception on Python, which `main` catches
   */
  @:noCompletion
  public static function finishReports(instrumentLevel:InstrumentationType)
  {
    if (hasReports)
    {
      updateReports(instrumentLevel);
    }
    else
    {
      endInstrumentation(instrumentLevel);
    }
  }

  /**
   * creates reports again, if instrumented code was running since the last ones
   */
  @:noCompletion
  public static function updateReports(instrumentLevel:InstrumentationType)
  {
    if (instrument.profiler.Profiler.hasNewData)
    {
      endInstrumentation(InstrumentationType.remove(instrumentLevel, Coverage));
    }
    if (instrument.coverage.CoverageContext.hasNewData)
    {
      endInstrumentation(InstrumentationType.remove(instrumentLevel, Profiling));
    }
  }

  public static function endInstrumentation(instrumentLevel:InstrumentationType)
  {
    hasReports = true;
    switch (instrumentLevel)
    {
      case None:
      case Coverage:
        instrument.coverage.Coverage.endCoverage();
      case Profiling:
        instrument.profiler.Profiler.endProfiler();
      case Both:
        instrument.profiler.Profiler.endProfiler();
        instrument.coverage.Coverage.endCoverage();
    }
  }

  /**
   * throws a caught exception again, with its original call stack where a target supports it
   */
  @:noCompletion
  public static function rethrow(exception:Dynamic)
  {
    #if neko
    neko.Lib.rethrow(exception);
    #elseif hl
    hl.Api.rethrow(exception);
    #elseif cpp
    cpp.Lib.rethrow(exception);
    #elseif cs
    cs.Lib.rethrow(exception);
    #elseif eval
    // throwing again replaces the original call stack
    Sys.stderr().writeString("Exception thrown at:" + CallStack.toString(CallStack.exceptionStack(true)) + "\n");
    throw exception;
    #else
    throw exception;
    #end
  }

  #if (sys || nodejs)
  public static function workspaceFileName(name:String):String
  {
    var workspace:String = workspaceFolder();
    if (!FileSystem.exists(workspace))
    {
      // program was built on another machine
      workspace = Sys.getCwd();
    }
    var filePath:String = Path.isAbsolute(name) ? name : Path.join([workspace, name]);
    var folder:String = Path.directory(filePath);
    if (folder.length > 0)
    {
      if (!FileSystem.exists(folder))
      {
        FileSystem.createDirectory(folder);
      }
    }
    return filePath;
  }
  #end
}
