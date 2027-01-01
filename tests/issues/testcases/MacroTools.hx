package issues.testcases;

import haxe.macro.Expr;
#if macro
import haxe.macro.Printer;
#end

/**
 * does not get instrumented, because its name doesn't start with the one of the test case
 */
class MacroTools
{
  public static macro function print(expr:Expr):Expr
  {
    return macro $v{new Printer().printExpr(expr)};
  }

  public static macro function printLast(object:Expr, expr:Expr):Expr
  {
    return macro $v{new Printer().printExpr(expr)};
  }

  public static macro function negate(expr:Expr):Expr
  {
    return macro !$expr;
  }

  public static function add(value:Int, other:Int):Int
  {
    return value + other;
  }
}
