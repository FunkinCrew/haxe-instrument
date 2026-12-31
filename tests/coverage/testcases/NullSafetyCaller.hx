package coverage.testcases;

@:nullSafety
class NullSafetyCaller
{
  static function create(values:Null<Array<Int>>):NullSafetyInlined
  {
    return new NullSafetyInlined(values);
  }
}
