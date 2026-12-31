package issues.testcases;

class DoubledReturn
{
  static function main()
  {
    var value:DoubledReturnValue = 1;
    trace(value.add(2));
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
