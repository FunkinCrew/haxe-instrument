package profiler.testcases;

/**
 * functions that only compile when the returned expression gets typed using the function's return type
 */
class ReturnTypes
{
  var received:Int = 0;

  public function new(returnEarly:Bool)
  {
    call(value -> received = value);
    var double = function(value:Int)
    {
      return value * 2;
    };
    check(double(received), 10);
    if (returnEarly)
    {
      return;
    }
    return doNothing();
  }

  function call(callback:(value:Int) -> Void)
  {
    callback(5);
  }

  function doNothing():Void
  {
  }

  function returnVoid():Void
  {
    return doNothing();
  }

  function create<T:Animal>():T
  {
    return cast new Dog();
  }

  function returnInferred():Dog
  {
    return create();
  }

  function returnSwitch(kind:Int):Box<Any>
  {
    return switch (kind)
    {
      case 0:
        new Box(1);
      case _:
        new Box("text");
    }
  }

  function returnStructure(x:Null<Int>):Point
  {
    return {
      x: x
    };
  }

  function returnTypeParameter<T>(value:T):T
  {
    return value;
  }

  function returnWithoutTypeHint(value:Int)
  {
    return value + 1;
  }

  function returnVoidWithoutTypeHint()
  {
    return doNothing();
  }

  function returnCallWithoutTypeHint(values:Array<Int>)
  {
    var offset:Int = 1;
    return values.map(function(value)
    {
      var doubled:Int = value * 2;
      return Std.int(Math.max(doubled, offset));
    }).join(",");
  }

  function returnNested():String
  {
    var addOne = function(value:Int)
    {
      return value + 1;
    };
    var nothing = function():Void
    {
      return doNothing();
    };
    nothing();
    return "value " + addOne(1);
  }

  function throwInOperands(value:Null<Int>, valid:Bool):Int
  {
    var checked:Int = valid ? 1 : throw "invalid";
    return checked + (value ?? throw "missing");
  }

  public function run()
  {
    new ReturnTypes(false);
    check(throwInOperands(1, true), 2);
    for (valid in [true, false])
    {
      try
      {
        throwInOperands(null, valid);
      }
      catch (e:String)
      {
        check(e, valid ? "missing" : "invalid");
      }
    }
    returnVoid();
    check(returnInferred().bark(), "woof");
    check(returnSwitch(0).value, 1);
    check(returnSwitch(1).value, "text");
    check(returnStructure(3).x, 3);
    check(returnTypeParameter("same"), "same");
    check(returnWithoutTypeHint(1), 2);
    returnVoidWithoutTypeHint();
    check(returnCallWithoutTypeHint([0, 2]), "1,4");
    check(new Pack<Dog>([new Dog()]).first().bark(), "woof");
    check(returnNested(), "value 2");
  }

  @:ignoreInstrument
  function check(actual:Any, expected:Any)
  {
    if (actual != expected)
    {
      throw 'expected $expected but it is $actual';
    }
  }
}

class Animal
{
  public function new()
  {
  }
}

class Dog extends Animal
{
  public function bark():String
  {
    return "woof";
  }
}

class Box<T>
{
  public final value:T;

  public function new(value:T)
  {
    this.value = value;
  }
}

class Pack<T:Animal>
{
  final members:Kennel<T>;

  public function new(animals:Array<T>)
  {
    members = new Kennel<T>(animals);
  }

  public function first():T
  {
    return members.first();
  }
}

class Kennel<T:Animal>
{
  final animals:Array<T>;

  public function new(animals:Array<T>)
  {
    this.animals = animals;
  }

  public function first()
  {
    return pick(animals, 0);
  }

  static function pick<T>(values:Array<T>, index:Int):T
  {
    return values[index];
  }
}

typedef Point =
{
  var x:Int;
  var ?y:Int;
}
