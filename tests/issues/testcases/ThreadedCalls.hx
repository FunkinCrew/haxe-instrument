package issues.testcases;

import sys.thread.Lock;
import sys.thread.Thread;

class ThreadedCalls
{
  static inline final THREADS:Int = 4;

  static function main()
  {
    var finished:Lock = new Lock();
    for (_ in 0...THREADS)
    {
      Thread.create(() ->
      {
        for (_ in 0...500)
        {
          work();
        }
        finished.release();
      });
    }
    for (_ in 0...THREADS)
    {
      finished.wait();
    }
  }

  static function work()
  {
  }
}
