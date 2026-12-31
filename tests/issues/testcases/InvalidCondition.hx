package issues.testcases;

/**
 * is not supposed to compile
 */
class InvalidCondition
{
  static function main()
  {
    var count:Int = 1;
    if (count) trace("not a Bool");
  }
}
