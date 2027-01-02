package issues.testcases;

/**
 * every result changes if one of its operators gets replaced by a similar one
 */
class InlineOperators
{
  static inline final ARITHMETIC:Int = arithmetic(17, 5);
  static inline final QUOTIENT:Float = divide(7, 2);
  static inline final WHOLE_QUOTIENT:Float = divide(6, 2);
  static inline final SHIFTED_LEFT:Int = shiftLeft(3, 4);
  static inline final SHIFTED_RIGHT:Int = shiftRight(-16, 2);
  static inline final SHIFTED_UNSIGNED:Int = shiftUnsigned(-16, 28);
  static inline final BITS:Int = flipBits(12, 10);
  static inline final NEGATIVE:Int = negate(4);
  static inline final SAME:Bool = isSame(2, 2);
  static inline final DIFFERENT:Bool = isSame(2, 3);
  static inline final LESS:Bool = isLess(2, 2);
  static inline final AT_MOST:Bool = isAtMost(2, 2);
  static inline final AT_LEAST:Bool = isAtLeast(2, 2);
  static inline final EITHER:Bool = isEither(false, true);
  static inline final NEITHER:Bool = isEither(false, false);
  static inline final INVERTED:Bool = invert(false);
  static inline final NOTHING:Null<String> = nothing(1);
  static inline final COUNTED:Int = count(5);

  static function main()
  {
    trace(ARITHMETIC, QUOTIENT, WHOLE_QUOTIENT, SHIFTED_LEFT, SHIFTED_RIGHT, SHIFTED_UNSIGNED, BITS, NEGATIVE);
    trace(SAME, DIFFERENT, LESS, AT_MOST, AT_LEAST, EITHER, NEITHER, INVERTED);
    trace(NOTHING, COUNTED);
  }

  static inline function arithmetic(a:Int, b:Int):Int
  {
    return a % b - b * 3;
  }

  static inline function divide(a:Float, b:Float):Float
  {
    return a / b;
  }

  static inline function shiftLeft(a:Int, b:Int):Int
  {
    return a << b;
  }

  static inline function shiftRight(a:Int, b:Int):Int
  {
    return a >> b;
  }

  static inline function shiftUnsigned(a:Int, b:Int):Int
  {
    return a >>> b;
  }

  static inline function flipBits(a:Int, b:Int):Int
  {
    return a ^ b;
  }

  static inline function negate(a:Int):Int
  {
    return -a;
  }

  static inline function isSame(a:Int, b:Int):Bool
  {
    return a == b;
  }

  static inline function isLess(a:Int, b:Int):Bool
  {
    return a < b;
  }

  static inline function isAtMost(a:Int, b:Int):Bool
  {
    return a <= b;
  }

  static inline function isAtLeast(a:Int, b:Int):Bool
  {
    return a >= b;
  }

  static inline function isEither(a:Bool, b:Bool):Bool
  {
    return a || b;
  }

  static inline function invert(a:Bool):Bool
  {
    return !a;
  }

  static inline function nothing(a:Int):Null<String>
  {
    return null;
  }

  static inline function count(a:Int):Int
  {
    var result:Int = a;
    result = result + 1;
    result += 2;
    return result;
  }
}
