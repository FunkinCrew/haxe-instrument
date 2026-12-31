package coverage.testcases;

/**
 * must not compile unless instrumentation turns null safety off
 */
@:nullSafety
class NullSafetyViolation
{
  static function lengthOf(value:Null<String>):Int
  {
    return value.length;
  }
}
