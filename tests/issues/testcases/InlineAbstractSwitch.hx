package issues.testcases;

class InlineAbstractSwitch
{
  static function main()
  {
    var first:InlineAbstractSwitchValue = First;
    var second:InlineAbstractSwitchValue = Second;
    trace(first.toNumber(), second.toNumber());
  }
}

enum Value
{
  First;
  Second;
}

abstract InlineAbstractSwitchValue(Value) from Value
{
  public inline function toNumber():Int
  {
    switch (this)
    {
      case First:
        return 1;
      case Second:
        return 2;
    }
  }
}
