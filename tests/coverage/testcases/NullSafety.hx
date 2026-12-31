package coverage.testcases;

import coverage.testee.ICoverageTestee;

@:nullSafety
class NullSafety implements ICoverageTestee
{
  public function new()
  {
  }

  function lengthOf(value:Null<String>):Int
  {
    if (value == null)
    {
      return 0;
    }
    return value.length;
  }

  public function run()
  {
    lengthOf(null);
    lengthOf("text");

    var safeAbstract:NullSafetyAbstract = "text";
    safeAbstract.compareLength(null);
    safeAbstract.compareLength("text");

    NullSafetyEnumAbstract.lengthOf(null);
    NullSafetyEnumAbstract.lengthOf("text");
  }
}

@:nullSafety
abstract NullSafetyAbstract(String) from String
{
  public function compareLength(value:Null<String>):Int
  {
    if (value == null)
    {
      return 0;
    }
    return value.length - this.length;
  }
}

@:nullSafety
enum abstract NullSafetyEnumAbstract(String)
{
  var First = "first";

  public static function lengthOf(value:Null<String>):Int
  {
    if (value == null)
    {
      return 0;
    }
    return value.length;
  }
}
