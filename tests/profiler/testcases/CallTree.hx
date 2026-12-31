package profiler.testcases;

/**
 * functions that used to end up in the wrong place of the call tree
 */
class CallTree
{
  public static function run()
  {
    catchFromInner();
    catchTwice();
    rethrow();
    switchWithoutDefault(2);
    switchAllCases(Second);
    arrows();
    after();
  }

  static function throwing()
  {
    throw "error";
  }

  static function passThrough()
  {
    throwing();
  }

  static function catchFromInner()
  {
    try
    {
      passThrough();
    }
    catch (e:String)
    {
      after();
    }
    after();
  }

  static function catchTwice()
  {
    for (i in 0...2)
    {
      try
      {
        passThrough();
      }
      catch (e:String)
      {
      }
    }
  }

  static function rethrow()
  {
    try
    {
      try
      {
        passThrough();
      }
      catch (e:String)
      {
        throw "other " + e;
      }
    }
    catch (e:String)
    {
      after();
    }
  }

  static function switchWithoutDefault(value:Int):Void
  {
    switch (value)
    {
      case 1:
        return;
    }
  }

  static function switchAllCases(value:Order)
  {
    switch (value)
    {
      case First:
        return 1;
      case Second:
        return 2;
    }
  }

  static function arrows()
  {
    callback(value ->
      arrowBody());
    callback(value ->
    {
      arrowBody();
      after();
    });
    callback(value ->
    {
      if (value > 0) return;
      arrowBody();
    });
  }

  static function callback(callback:(value:Int) -> Void)
  {
    callback(1);
  }

  static function arrowBody():Int
  {
    return 1;
  }

  static function after()
  {
  }
}

enum Order
{
  First;
  Second;
}
