package coverage.testcases;

import coverage.testee.ICoverageTestee;

class NullCoalescing implements ICoverageTestee
{
  public function new()
  {
  }

  function convertRight(name:Null<String>):BlendMode
  {
    return name ?? "normal";
  }

  function notNullable(values:{count:Int}):Int
  {
    return values.count ?? 5;
  }

  function nullableInt(value:Null<Int>):Int
  {
    return value ?? 5;
  }

  function nullableBool(value:Null<Bool>):Bool
  {
    return value ?? true;
  }

  function widen(value:Null<Int>):Float
  {
    return value ?? 0.5;
  }

  function emptyObject(options:Null<{?name:String}>):{?name:String}
  {
    return options ?? {};
  }

  function chained(first:Null<String>, second:Null<String>):String
  {
    return first ?? second ?? "none";
  }

  @:ignoreCoverage
  function check(actual:Any, expected:Any)
  {
    if (actual != expected)
    {
      throw 'expected $expected but it is $actual';
    }
  }

  public function run()
  {
    check(convertRight(null), Normal);
    check(convertRight("add"), Add);
    check(notNullable({count: 0}), 0);
    check(nullableInt(null), 5);
    check(nullableInt(0), 0);
    check(nullableBool(null), true);
    check(nullableBool(false), false);
    check(widen(null), 0.5);
    check(widen(2), 2);
    check(emptyObject(null).name, null);
    check(emptyObject({name: "a"}).name, "a");
    check(chained("a", null), "a");
    check(chained(null, "b"), "b");
    check(chained(null, null), "none");
  }
}

enum abstract BlendMode(Int)
{
  var Normal = 0;
  var Add = 1;

  @:from
  static function fromString(name:String):BlendMode
  {
    return name == "add" ? Add : Normal;
  }
}
