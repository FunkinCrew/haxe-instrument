package issues.testcases;

class ExitDuringCalls
{
  static function main()
  {
    finished();
    stop();
  }

  static function finished()
  {
  }

  static function stop()
  {
    Sys.sleep(0.1);
    Sys.exit(0);
  }
}
