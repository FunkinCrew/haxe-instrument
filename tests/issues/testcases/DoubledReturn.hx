package issues.testcases;

class DoubledReturn
{
  static function main()
  {
    var value:DoubledReturnValue = 1;
    trace(value.add(2));
    trace(withoutHint(3));
    returnVoid();
    var explicitReturn = (value:Int) -> return value + 1;
    trace(explicitReturn(4));
  }

  static function withoutHint(value:Int)
  {
    return return value * 2;
  }

  static function returnVoid()
  {
    return return trace("Void");
  }
}

abstract DoubledReturnValue(Int) from Int
{
  /**
   * functions of abstracts stay inline when they get instrumented
   */
  public inline function add(value:Int):Int
  {
    return return this + value;
  }
}
