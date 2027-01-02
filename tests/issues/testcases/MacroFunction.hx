package issues.testcases;

class MacroFunction
{
  static function main()
  {
    makeValue();
    MacroFunctionsOnly.makeValue();
  }

  static function unused() // unused
  {
  }

  macro static function makeValue() // macro
  {
    return macro 1;
  }
}
