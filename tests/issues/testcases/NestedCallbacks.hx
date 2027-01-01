package issues.testcases;

class NestedCallbacks
{
  static function main()
  {
    run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> value()))))))))));
  }

  static function run<T>(callback:() -> T):T
  {
    return callback();
  }

  /**
   * prints a line every time the compiler looks at a call
   */
  macro static function value()
  {
    Sys.println("typed");
    return macro 1;
  }
}
