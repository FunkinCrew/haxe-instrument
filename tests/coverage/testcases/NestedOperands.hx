package coverage.testcases;

import coverage.testee.ICoverageTestee;

class NestedOperands implements ICoverageTestee
{
  public function new()
  {
  }

  function ternary(outer:Bool, inner:Bool):Int
  {
    return outer
      ? (inner ? 1 : 2)
      : (inner ? 3 : 4);
  }

  function nullCoalescing(value:Null<Int>, inner:Bool):Int
  {
    return value
      ?? (inner ? 5 : 6);
  }

  function callback(create:Bool):Null<() -> Void>
  {
    return create
      ? () -> doNothing()
      : null;
  }

  function doNothing()
  {
  }

  public function run()
  {
    ternary(true, true);
    ternary(false, false);
    nullCoalescing(0, true);
    nullCoalescing(null, true);
    callback(true);
    callback(false);
  }
}
