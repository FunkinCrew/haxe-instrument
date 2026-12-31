package coverage.testcases;

import coverage.testee.ICoverageTestee;

class Comprehensions implements ICoverageTestee
{
  public function new()
  {
  }

  function filter(values:Array<Int>):Array<Int>
  {
    return [for (value in values) if (value > 1) value];
  }

  function filterInBlock(values:Array<Int>):Array<Int>
  {
    return [for (value in values)
    {
      var doubled:Int = value * 2;
      if (doubled > 2) doubled;
    }];
  }

  function filterElseIf(values:Array<Int>):Array<Int>
  {
    return [for (value in values) if (value == 1) 10 else if (value == 2) 20];
  }

  function filterNested(values:Array<Int>):Array<Int>
  {
    return [for (a in values) for (b in values) if (a > b) a * 10 + b];
  }

  function filterMap(values:Array<Int>):Map<Int, String>
  {
    return [for (value in values) if (value > 1) value => 'value $value'];
  }

  function throwOnNegative(values:Array<Int>):Array<Int>
  {
    return [for (value in values) if (value < 0) throw "negative"];
  }

  @:ignoreCoverage
  function check(actual:Any, expected:Any)
  {
    if (Std.string(actual) != Std.string(expected))
    {
      throw 'expected $expected but it is $actual';
    }
  }

  public function run()
  {
    check(filter([1, 2, 3]), [2, 3]);
    check(filterInBlock([1, 2, 3]), [4, 6]);
    check(filterElseIf([1, 2, 3]), [10, 20]);
    check(filterNested([1, 2, 3]), [21, 31, 32]);

    var map:Map<Int, String> = filterMap([1, 2]);
    check([for (key in map.keys()) key], [2]);
    check(map.get(2), "value 2");

    check(throwOnNegative([1]), []);
    try
    {
      throwOnNegative([-1]);
    }
    catch (e:String)
    {
      check(e, "negative");
    }
  }
}
