package issues.testcases;

class MacroFunction
{
  static function main()
  {
    makeValue();
  }

  static function unused()
  {
  }

  macro static function makeValue() // macro
  {
    return macro 1;
  }
}
