package issues.testcases;

class ComparisonOperators
{
  static function main()
  {
    var a:Vector = new Values(1, 4);
    var b:Vector = new Values(2, 3);
    var smaller:Values = a < b;
    var equal:Values = a == b;
    trace(smaller.x, smaller.y, equal.x, equal.y);
  }
}

class Values
{
  public var x:Int;
  public var y:Int;

  public function new(x:Int, y:Int)
  {
    this.x = x;
    this.y = y;
  }
}

/**
 * compares every component, like SIMD types do
 */
@:forward
abstract Vector(Values) from Values
{
  @:op(A < B)
  static function lessThan(a:Vector, b:Vector):Values
  {
    return new Values(a.x < b.x ? 1 : 0, a.y < b.y ? 1 : 0);
  }

  @:op(A == B)
  static function equals(a:Vector, b:Vector):Values
  {
    return new Values(a.x == b.x ? 1 : 0, a.y == b.y ? 1 : 0);
  }
}
