package instrument;

#if macro
import haxe.Exception;
import haxe.macro.Context;
import haxe.macro.Expr.Binop;
import haxe.macro.Type;

/**
 * calculates values of inline variables that use instrumented inline functions.
 * Haxe only accepts constants for inline variables, but can't reduce an expression with calls that record data to a constant
 */
class InlineConstant
{
  /**
   * marks functions that only stopped being inline because of their instrumentation
   */
  public static inline final WAS_INLINE_META:String = ":instrumentWasInline";

  var locals:Map<Int, Dynamic>;
  var hasRecordingCalls:Bool;

  function new()
  {
    locals = new Map<Int, Dynamic>();
    hasRecordingCalls = false;
  }

  /**
   * @return constant with the same value and type as an expression,
   * or `null` if it's not constant, or doesn't contain any instrumented code
   */
  public static function evaluate(expr:TypedExpr):Null<TypedExpr>
  {
    var evaluator:InlineConstant = new InlineConstant();
    try
    {
      var constant:TConstant = toConstant(evaluator.getValue(expr), expr.t);
      return evaluator.hasRecordingCalls ? {expr: TConst(constant), t: expr.t, pos: expr.pos} : null;
    }
    catch (e:NotConstantException)
    {
      return null;
    }
  }

  static function toConstant(value:Dynamic, type:Type):TConstant
  {
    if (value == null)
    {
      return TNull;
    }
    if (value is String)
    {
      return TString(value);
    }
    if (value is Bool)
    {
      return TBool(value);
    }
    var isFloat:Bool = Context.followWithAbstracts(type).match(TAbstract(_.get() => {pack: [], name: "Float"}, _));
    if (value is Int && !isFloat)
    {
      return TInt(value);
    }
    var text:String = Std.string(value);
    return TFloat(~/^-?[0-9]+$/.match(text) ? '$text.0' : text);
  }

  function getValue(expr:TypedExpr):Dynamic
  {
    return switch (expr.expr)
    {
      case TConst(TInt(value)):
        value;
      case TConst(TFloat(value)):
        Std.parseFloat(value);
      case TConst(TString(value)):
        value;
      case TConst(TBool(value)):
        value;
      case TConst(TNull):
        null;
      case TLocal(variable) if (locals.exists(variable.id)):
        locals.get(variable.id);
      case TVar(variable, value):
        locals.set(variable.id, value == null ? null : getValue(value));
        null;
      case TParenthesis(e) | TMeta(_, e) | TCast(e, null):
        getValue(e);
      case TBlock(exprs):
        var result:Dynamic = null;
        for (e in exprs)
        {
          result = getValue(e);
        }
        result;
      case TIf(condition, ifExpr, elseExpr):
        if (getValue(condition) == true)
        {
          getValue(ifExpr);
        }
        else
        {
          elseExpr == null ? null : getValue(elseExpr);
        }
      case TBinop(OpAssign, {expr: TLocal(variable)}, value):
        assign(variable, getValue(value));
      case TBinop(OpAssignOp(op), target = {expr: TLocal(variable)}, value):
        assign(variable, calculate(op, getValue(target), getValue(value)));
      case TBinop(OpBoolAnd, left, right):
        getValue(left) == true && getValue(right) == true;
      case TBinop(OpBoolOr, left, right):
        getValue(left) == true || getValue(right) == true;
      case TBinop(op, left, right):
        calculate(op, getValue(left), getValue(right));
      case TUnop(OpNeg, _, e):
        -getValue(e);
      case TUnop(OpNot, _, e):
        getValue(e) != true;
      case TUnop(OpNegBits, _, e):
        ~(getValue(e) : Int);
      case TReturn(value):
        throw new ReturnException(value == null ? null : getValue(value));
      case TCall({expr: TField(_, FStatic(_, _.get() => field))}, args) if (field.meta.has(WAS_INLINE_META)):
        call(field, args);
      case TCall({expr: TField(_, FStatic(_.get() => cls, _.get() => field))}, args):
        getRecordedValue('${cls.pack.join(".")}.${cls.name}.${field.name}', args);
      case _:
        throw new NotConstantException();
    }
  }

  function assign(variable:TVar, value:Dynamic):Dynamic
  {
    locals.set(variable.id, value);
    return value;
  }

  function call(field:ClassField, args:Array<TypedExpr>):Dynamic
  {
    switch (field.expr()?.expr)
    {
      case TFunction(func) if (func.args.length == args.length):
        for (index => arg in func.args)
        {
          locals.set(arg.v.id, getValue(args[index]));
        }
        try
        {
          return getValue(func.expr);
        }
        catch (e:ReturnException)
        {
          return e.value;
        }
      case _:
        throw new NotConstantException();
    }
  }

  /**
   * @return value of a call that records data, which is the value passed to it
   */
  function getRecordedValue(functionName:String, args:Array<TypedExpr>):Dynamic
  {
    hasRecordingCalls = true;
    return switch (functionName)
    {
      case "instrument.coverage.CoverageContext.logComparison" | "instrument.coverage.CoverageContext.logCondition" | "instrument.coverage.CoverageContext.logNotNull":
        getValue(args[args.length - 1]);
      case "instrument.coverage.CoverageContext.logExpression" | "instrument.coverage.CoverageContext.logBranch":
        null;
      case "instrument.profiler.Profiler.enterFunction" | "instrument.profiler.Profiler.exitFunction":
        null;
      case _:
        throw new NotConstantException();
    }
  }

  static function calculate(op:Binop, left:Dynamic, right:Dynamic):Dynamic
  {
    return switch (op)
    {
      case OpAdd:
        left + right;
      case OpSub:
        left - right;
      case OpMult:
        left * right;
      case OpDiv:
        (left : Float) / (right : Float);
      case OpMod:
        left % right;
      case OpEq:
        left == right;
      case OpNotEq:
        left != right;
      case OpGt:
        left > right;
      case OpGte:
        left >= right;
      case OpLt:
        left < right;
      case OpLte:
        left <= right;
      case OpAnd:
        (left : Int) & (right : Int);
      case OpOr:
        (left : Int) | (right : Int);
      case OpXor:
        (left : Int) ^ (right : Int);
      case OpShl:
        (left : Int) << (right : Int);
      case OpShr:
        (left : Int) >> (right : Int);
      case OpUShr:
        (left : Int) >>> (right : Int);
      case _:
        throw new NotConstantException();
    }
  }
}

private class ReturnException extends Exception
{
  public final value:Dynamic;

  public function new(value:Dynamic)
  {
    super("return");
    this.value = value;
  }
}

private class NotConstantException extends Exception
{
  public function new()
  {
    super("expression is not constant");
  }
}
#end
