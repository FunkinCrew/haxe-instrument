package coverage.testcases;

/**
 * its functions stay `inline` when instrumented, so their code ends up in the types calling them
 */
abstract NullSafetyInlined(Array<Int>)
{
  public inline function new(?values:Array<Int>)
  {
    if (values != null)
    {
      this = copy(values);
    }
    else
    {
      this = [];
    }
  }

  static function copy(values:Array<Int>):Array<Int>
  {
    return values.copy();
  }
}
