package issues.testcases;

class ExitArguments
{
  static function main()
  {
    Sys.exit(exitCode());
  }

  static function exitCode():Int // exit code
  {
    return 0;
  }

  static function unused() // unused
  {
  }
}
