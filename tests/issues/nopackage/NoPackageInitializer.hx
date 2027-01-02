class NoPackageInitializer
{
  static var value:Int = makeValue();

  static function main()
  {
    trace(value);
  }

  static function makeValue():Int
  {
    return 5;
  }
}
