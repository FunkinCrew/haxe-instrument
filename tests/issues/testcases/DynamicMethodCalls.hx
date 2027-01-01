package issues.testcases;

using issues.testcases.DynamicMethodCalls.DynamicExtension;

class DynamicMethodCalls
{
  static function main()
  {
    var flag:Bool = Std.random(1) == 0;
    var number:Null<Int> = flag ? null : 1;
    var holder = {inner: {node: (new Node("field") : Dynamic)}};
    var node:Dynamic = new Node("variable");
    var typed:Node = new Node("typed");
    var missing:Dynamic = flag ? null : node;

    trace(node.show("ternary", flag ? 1 : 2));
    trace(node.show("comparison", 2 > 1));
    trace(node.show(flag && !flag ? "and" : "or", flag || !flag));
    trace(node.show("null coalescing", number ?? 3));
    trace(node.show("if", if (flag) 4 else 5));
    trace(node.show("switch", switch (number)
    {
      case null: 6;
      case _: 7;
    }));
    trace(holder.inner.node.show("path", flag ? 1 : 2));
    trace(node.same(flag ? 1 : 2).same(flag ? 3 : 4).show("chain", flag ? 5 : 6));
    trace(typed.show("typed", flag ? 1 : 2));
    trace(typed.same(flag ? 1 : 2).show("typed chain", flag ? 1 : 2));
    trace(node?.show("safe", flag ? 1 : 2));
    trace(missing?.show("missing", flag ? 1 : 2));
    trace((untyped node).show("untyped", flag ? 1 : 2));
    trace(typed.extended(flag ? 1 : 2));
    trace("a,b".split(flag ? "," : ";").length);

    var sum:Int = node.add(flag ? 1 : 2, 2);
    trace(sum + 1);
    node.add(flag ? 1 : 2, 2);
  }
}

class Node
{
  var name:String;

  public function new(name:String)
  {
    this.name = name;
  }

  @:keep
  public function show(text:String, value:Dynamic):String
  {
    return '$name $text $value';
  }

  @:keep
  public function same(value:Int):Dynamic
  {
    return this;
  }

  @:keep
  public function add(first:Int, second:Int):Int
  {
    return name.length + first + second;
  }
}

class DynamicExtension
{
  public static function extended(node:Node, value:Int):String
  {
    return node.show("extension", value);
  }
}
