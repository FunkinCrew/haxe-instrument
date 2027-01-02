package issues.testcases;

class NestedTernary
{
  static function main()
  {
    choose(true, true, true);
  }

  static function choose(first:Bool, second:Bool, third:Bool):Int
  {
    return first ? (second ? 1 : 2) : (third ? 3 : 4); // only one
  }
}
