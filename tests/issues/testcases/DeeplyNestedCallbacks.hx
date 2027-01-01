package issues.testcases;

class DeeplyNestedCallbacks
{
  static function main()
  {
    Sys.println(run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(
      () -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(
      () -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(
      () -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(
      () -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(() -> run(
      () -> 1)))))))))))))))))))))))))))))))))))))))))))))));
  }

  static function run<T>(callback:() -> T):T
  {
    return callback();
  }
}
