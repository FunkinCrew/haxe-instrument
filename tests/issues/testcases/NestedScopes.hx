package issues.testcases;

class NestedScopes
{
  static function main()
  {
    var value:Int = 1;
    {
      var value:Int = 2;
      value++;
    }
    trace(value);
    {
      var value:String = "other type";
      {
        final value:Float = 0.5;
        trace(value);
      }
      trace(value);
    }
    value++;
    trace(value);

    var getters:Array<() -> Int> = [];
    {
      var captured:Int = 10;
      getters.push(() -> captured);
    }
    {
      var captured:Int = 20;
      getters.push(() -> captured);
    }
    trace([for (getter in getters) getter()]);
  }
}
