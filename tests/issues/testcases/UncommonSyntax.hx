package issues.testcases;

class UncommonSyntax
{
  static var initialized(default, null):Int = double(21);

  static function main()
  {
    trace(emptyCases(1), emptyCases(2), emptyCases(3));
    trace(withUntyped(4), callInline(3), initialized);
    trace(new UncommonSyntaxChild().limit(5));
  }

  static function emptyCases(value:Int):String
  {
    var result:String = "unchanged";
    switch (value)
    {
      case 1:
      case 2:
        result = "changed";
      case 10: // never ten
      default:
    }
    return result;
  }

  static function withUntyped(value:Int):Int
  {
    return untyped (value + 1);
  }

  static function callInline(value:Int):Int
  {
    return inline double(value);
  }

  static function double(value:Int):Int
  {
    return value * 2;
  }
}

class UncommonSyntaxParent
{
  public function new()
  {
  }

  public function limit(value:Int):Int
  {
    return value * 10;
  }
}

class UncommonSyntaxChild extends UncommonSyntaxParent
{
  override public function limit(value:Int):Int
  {
    return super.limit(value > 3 ? 3 : value) + 1;
  }
}
