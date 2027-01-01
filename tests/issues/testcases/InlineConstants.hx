package issues.testcases;

class InlineConstants
{
  static inline var FROM_FUNCTION:Int = InlineConstantsMath.double(4);
  static inline final PREFERRED:InlineConstantsFlags = InlineConstantsFlags.BOTH;

  static function main()
  {
    trace(InlineConstantsFlags.FIRST, InlineConstantsFlags.BOTH, InlineConstantsFlags.CLAMPED, InlineConstantsFlags.CONVERTED);
    trace(InlineConstantsMath.HALF, InlineConstantsMath.NAME, InlineConstantsMath.IS_BIG, InlineConstantsMath.MASK);
    trace(FROM_FUNCTION, PREFERRED, InlineConstantsLevel.LOW, InlineConstantsLevel.HIGH, OtherConstants.FLAGS, InlineConstantsTools.SIZE);
    trace(describe(), describe(InlineConstantsFlags.FIRST), describe(new InlineConstantsFlags(100)));
  }

  static function describe(flags:InlineConstantsFlags = InlineConstantsFlags.BOTH):String
  {
    return switch (flags)
    {
      case InlineConstantsFlags.FIRST: "first";
      case InlineConstantsFlags.BOTH: "both";
      case _: "other";
    }
  }
}

/**
 * does not get instrumented, because its name doesn't start with the one of the test case
 */
class OtherConstants
{
  public static inline var FLAGS:InlineConstantsFlags = new InlineConstantsFlags(1) | new InlineConstantsFlags(4);
}

class InlineConstantsTools
{
  public static inline var SIZE:Int = toPixels(3);

  static inline function toPixels(tiles:Int):Int
  {
    if (tiles < 0)
    {
      return 0;
    }
    return tiles * 16;
  }
}

abstract InlineConstantsFlags(Int)
{
  public static inline var FIRST:InlineConstantsFlags = new InlineConstantsFlags(1);
  public static inline var SECOND:InlineConstantsFlags = new InlineConstantsFlags(1 << 1);
  public static inline var BOTH:InlineConstantsFlags = FIRST | SECOND;
  public static inline var CLAMPED:InlineConstantsFlags = clamp(50);
  public static inline var CONVERTED:InlineConstantsFlags = 7;

  public inline function new(value:Int)
  {
    this = value;
  }

  static inline function clamp(value:Int):InlineConstantsFlags
  {
    return new InlineConstantsFlags(value > 15 ? 15 : value);
  }

  @:from static inline function fromInt(value:Int):InlineConstantsFlags
  {
    return new InlineConstantsFlags(value + 1);
  }

  @:op(A | B) inline function or(other:InlineConstantsFlags):InlineConstantsFlags
  {
    return new InlineConstantsFlags(this | other.toInt());
  }

  inline function toInt():Int
  {
    return this;
  }
}

abstract InlineConstantsMath(Float)
{
  public static inline var HALF:InlineConstantsMath = new InlineConstantsMath(2);
  public static inline var NAME:String = prefix("name");
  public static inline var IS_BIG:Bool = isBig(20);
  public static inline var MASK:Int = ~double(8) & 0xFF;

  inline function new(value:Float)
  {
    this = value / 4;
  }

  public static inline function double(value:Int):Int
  {
    return value * 2;
  }

  static inline function prefix(name:String):String
  {
    return "my " + name;
  }

  static inline function isBig(value:Int):Bool
  {
    return value > 10 && value != 11;
  }
}

enum abstract InlineConstantsLevel(Int)
{
  var LOW = 1;
  var HIGH = InlineConstantsMath.double(5);
}
