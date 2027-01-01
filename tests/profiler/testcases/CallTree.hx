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
    inlineFunctions(Second, 2);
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

  static function inlineFunctions(order:CallTreeOrder, value:CallTreeNumber)
  {
    inline function localInline(order:Order):Int
    {
      switch (order)
      {
        case First:
          return 1;
        case Second:
          return 2;
      }
    }
    localInline(order);
    order.toNumber();
    value.check();
    after();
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

/**
 * functions of abstracts stay inline
 */
abstract CallTreeOrder(Order) from Order to Order
{
  public inline function toNumber():Int
  {
    switch (this)
    {
      case First:
        return 1;
      case Second:
        return 2;
    }
  }
}

abstract CallTreeNumber(Int) from Int
{
  public inline function check():Void
  {
    switch (this)
    {
      case 1:
        throw "invalid";
    }
  }
}
