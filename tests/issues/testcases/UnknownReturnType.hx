package issues.testcases;

class UnknownReturnType
{
  static function main()
  {
    callTwice(() -> [calculate()]);
  }

  static function callTwice<T>(callback:() -> Array<T>):Array<T>
  {
    return callback();
  }

  static function calculate():Int
  {
    return 1;
  }
}
