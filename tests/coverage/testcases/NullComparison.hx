package coverage.testcases;

import coverage.testee.ICoverageTestee;

class NullComparison implements ICoverageTestee
{
  public function new()
  {
  }

  function isNull(value:OverloadedEquals):Bool
  {
    return value == null;
  }

  function isNullReversed(value:OverloadedEquals):Bool
  {
    return null == value;
  }

  function isNotNull(value:OverloadedEquals):Bool
  {
    return value != null;
  }

  public function run()
  {
    var value:OverloadedEquals = new OverloadedEquals(1);
    if (isNull(value) || isNullReversed(value) || !isNotNull(value))
    {
      throw "value should not be null";
    }
    if (!isNull(null) || !isNullReversed(null) || isNotNull(null))
    {
      throw "value should be null";
    }
  }
}

/**
 * like many abstracts, its operators can't handle null
 */
abstract OverloadedEquals(
  {number:Int})
{
  public function new(number:Int)
  {
    this = {
      number: number
    };
  }

  @:op(A == B)
  function equals(other:OverloadedEquals):Bool
  {
    return this.number == other.getNumber();
  }

  @:op(A != B)
  function notEquals(other:OverloadedEquals):Bool
  {
    return this.number != other.getNumber();
  }

  function getNumber():Int
  {
    return this.number;
  }
}
