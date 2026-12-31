package issues.testcases;

import haxe.Timer;

class AfterMain
{
  static function main()
  {
    Timer.delay(onTimer, 20);
  }

  static function onTimer() // timer
  {
  }

  static function unused() // unused
  {
  }
}
