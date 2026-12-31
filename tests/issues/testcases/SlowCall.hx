package issues.testcases;

class SlowCall
{
  static function main()
  {
    wait();
  }

  static function wait()
  {
    Sys.sleep(0.1);
  }
}
