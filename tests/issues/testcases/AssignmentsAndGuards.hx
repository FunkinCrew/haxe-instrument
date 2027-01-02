package issues.testcases;

class AssignmentsAndGuards
{
  static var created:Int = 0;
  static var shared:Null<Array<Int>> = null;

  static function main()
  {
    trace(getShared() == getShared(), created);
    trace(describe(), describe({size: 1}), describe({name: "custom"}));
    trace(returnDefault(null), returnDefault(4));
    var name:Null<String> = null;
    run(() -> name ??= "first");
    run(() -> name ??= "second");
    trace(name);

    trace([for (tree in [Leaf(9), Leaf(3), Leaf(2), Leaf(100), Node(Leaf(1), Leaf(1)), Node(Leaf(1), Leaf(3)), Node(Leaf(1), Leaf(2))]) match(tree, 5)]);
    trace(inline area(created > 5 ? 4 : 5, inline area(2, 3)));
  }

  static function getShared():Array<Int>
  {
    return shared ??= [++created];
  }

  static function describe(?options:{?size:Int, ?name:String, ?items:Array<Int>}):String
  {
    options ??= {};
    options.size ??= 3;
    options.name ??= options.size > 2 ? "big" : "small";
    (options.items ??= []).push(1);
    return options.name + options.items.length;
  }

  static function returnDefault(value:Null<Int>):Int
  {
    value ??= return -1;
    return value;
  }

  static function run(callback:() -> Void)
  {
    callback();
  }

  static function match(tree:AssignmentsAndGuardsTree, limit:Int):String
  {
    return switch (tree)
    {
      case Leaf(value) if (value > limit && value != 100): "large" + value;
      case Leaf(value) if (isOdd(value)): "odd";
      case Leaf(_): "other";
      case Node(Leaf(first), Leaf(second)) if (first == second): "same";
      case Node(first, second) if (match(first, limit) == match(second, limit)): "similar";
      case Node(_): "node";
    }
  }

  static function isOdd(value:Int):Bool
  {
    return value % 2 == 1;
  }

  static inline function area(width:Int, height:Int):Int
  {
    return width * height;
  }
}

enum AssignmentsAndGuardsTree
{
  Leaf(value:Int);
  Node(first:AssignmentsAndGuardsTree, second:AssignmentsAndGuardsTree);
}
