package issues.testcases;

class SlowCall
{
  static function main() // entry point
  {
    wait();
  }

  static function wait()
  {
    Sys.sleep(0.1);
  }
}
